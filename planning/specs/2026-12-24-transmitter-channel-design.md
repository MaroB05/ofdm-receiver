# Transmitter and Channel Design

Status: awaiting approval. Date: 2026-12-24. "std" means IEEE Std 802.11a-1999.

## Intent

Send a text file through an IEEE 802.11a transmitter and a configurable indoor channel, and recover the same text at the receiver. This document covers the transmitter and channel. The receiver (Tasks 1–7 in `planning/REQUIREMENTS.md`) gets its own design and is tested with the signals produced here.

**Goals**
- The transmitted waveform follows the standard for 12 Mbit/s (QPSK, rate 1/2).
- The channel is one reusable module in which every effect can be configured or switched off.
- Packet size is configurable for testing.
- Results are repeatable from a seed, and the channel reports the true values that tests need.

**Non-goals:** other data rates, puncturing, MAC headers, RF upconversion, source compression, sample clock offset, fractional timing offset.

## Approaches considered

| Approach | Trade-off | Decision |
|---|---|---|
| Own blocks, with library functions for coding, mapping and FFT | More code, but every block can be explained and tested | **Chosen** |
| `wlanWaveformGenerator` as the transmitter | Very little code, but hides every block the group must explain | Used in tests only |
| Everything by hand, including the encoder and FFT | No benefit, as the brief allows library functions | Rejected |

## Configuration

| Field | Default | Meaning |
|---|---|---|
| `tx.inputFile` | `data/input.txt` | File read as raw bytes |
| `tx.payloadBytes` | 1000 | Text bytes per packet, integer 1–4091 |
| `tx.scramblerSeed` | `[1 0 1 1 1 0 1]` | Non-zero 7-bit state (the std Annex G example) |
| `ch.padBefore`, `ch.padAfter` | 100, 100 | Zero samples around the packet; `padBefore` is the timing offset |
| `ch.fading` | `'tgn'` | `'none'`, `'static'`, `'tgn'` or `'custom'` |
| `ch.static.delays`, `.gains` | `[0 3 7]`, `[1 0.5 0.25]` | Integer sample delays and complex gains, used exactly as given |
| `ch.tgn.model`, `.speedKmh`, `.distanceM` | `'Model-D'`, 1.2, 10 | Indoor office; the distance is at the model's 10 m breakpoint, so there is no line of sight |
| `ch.custom.delays`, `.gainsdB`, `.dopplerHz`, `.kFactor` | none; required in this mode | Delays in seconds; `kFactor = []` gives Rayleigh, a value gives Rician |
| `ch.cfoHz` | 0 | Carrier frequency offset |
| `ch.snrdB` | 20 | `Inf` disables noise |
| `ch.seed` | 1 | Packet k uses its own random stream derived from this seed |

Invalid values stop with an error that names the field.

### Effect of packet size

| Text bytes | Data symbols | Samples | Duration |
|---|---|---|---|
| 1 | 2 | 560 | 28 µs |
| 100 | 18 | 1840 | 92 µs |
| 1000 | 168 | 13840 | 692 µs |
| 4091 (maximum) | 683 | 55040 | 2752 µs |

Longer packets accumulate more phase rotation from residual CFO, so they need pilot tracking in the receiver. The last packet of a file may be shorter than `payloadBytes`.

## Transmitter

| # | Module | Behaviour | Standard | Implementation |
|---|---|---|---|---|
| 1 | Read and split | Bytes into packets of up to `payloadBytes`; an empty file is an error | LENGTH 1–4095 (17.2.2.1) | `fread` |
| 2 | CRC-32 | Appends the 4-byte IEEE 802 CRC-32 to form the PSDU | MAC-layer FCS, checked in 17.3.12 | Own |
| 3 | Bytes to bits | Bit 0 of each byte first | 17.3.5.4 | Own |
| 4 | Assemble DATA | 16 zero SERVICE bits + PSDU + 6 tail zeros + pad zeros, to a multiple of 48 | eq. 11–13 | Own |
| 5 | Scramble | x⁷ + x⁴ + 1; the 6 tail bits are set back to zero, pad bits stay scrambled | 17.3.5.2, 17.3.5.4 | Own |
| 6 | Channel coding | Convolutional, rate 1/2, K = 7, 133/171 octal, A before B | 17.3.5.5 | `convenc`, `poly2trellis(7,[133 171])` |
| 7 | Interleave | Per symbol: 96 bits (DATA) or 48 bits (SIGNAL) | eq. 15–17 | Own |
| 8 | Map | DATA: QPSK, 00 → (−1−j)/√2. SIGNAL: BPSK, 0 → −1 | Tables 81–83 | `qammod(...,4,[1 0 3 2])` with bit input and unit average power; `2b−1` for BPSK |
| 9 | SIGNAL bits | RATE 0101, reserved 0, LENGTH LSB first, even parity, 6 zeros; not scrambled | 17.3.4 | Own |
| 10 | Carriers and pilots | 48 data carriers in M(k) order; pilots {1, 1, 1, −1} at {−21, −7, 7, 21} times polarity p₀ for SIGNAL and p₁ onward for DATA, repeating every 127 | eq. 22–25 | Own |
| 11 | IFFT and CP | 64-point `ifft` (includes 1/64), 16-sample CP | 17.3.5.9 | `ifft` |
| 12 | Preamble | STF 160 samples, LTF 32 + 64 + 64, same scaling as step 11 | 17.3.3 | Own, `ifft` |
| 13 | Join | Preamble, SIGNAL, DATA, with rectangular windowing | 17.3.2.4 | Own |

Output per packet: a complex column vector at 20 MHz, plus the PSDU bits, coded bits and mapped symbols for tests.

## Channel

Order: timing offset → fading → CFO → AWGN. The standard does not define a channel model.

- **Fading modes.** `static` uses `filter`. `tgn` uses `wlanTGnChannel` at 20 MHz and 5.25 GHz. `custom` uses `comm.RayleighChannel` or `comm.RicianChannel`. The statistical modes have unit average gain.
- **New channel for every packet**, repeatable from `ch.seed`. Noise and fading use separate random streams.
- **CFO** uses `frequencyOffset`, which matches the brief's convention r[n] = s[n]·e^(j2πΔfn/fs), with n = 0 at the first output sample.
- **SNR** is the transmitted packet's average power divided by noise power, per time sample. It does not change when the packet fades. SNR per active subcarrier is 10·log₁₀(64/52) ≈ 0.9 dB higher.
- **Nothing is cut off:** extra zeros are added internally to cover the channel delay.

Output: the received samples and a `truth` struct with the packet start (including the filter's own delay), CFO, noise variance, path delays, path gains and channel filter coefficients. The last two give the exact channel response. `tx_file` and `apply_channel` check their own settings on every call.

## Files

```
planning/          requirements, specs and plans
docs/              project brief and the 802.11a standard (local copies)
data/              input and output text files
code/
  setup_paths.m, run_tests.m
  config/          defaults and checks
  tx/              one function per module above, plus tx_packet.m and tx_file.m
  channel/         apply_channel.m and one helper per fading mode
  tests/           matlab.unittest classes
```

## Tests

1. Preamble and SIGNAL match the std Annex G tables to their printed precision, except the samples Annex G windows.
2. The scrambler reproduces the 127-bit sequence in std 17.3.5.4.
3. The CRC-32 of the text `123456789` is `CBF43926`.
4. The full packet matches `wlanWaveformGenerator` for the same bits and seed, after matching the amplitude scale, at sizes 1, 100, 1000 and 4091.
5. Each channel effect is tested alone: measured SNR within 0.1 dB, exact timing, CFO phase ramp, and `static` output equal to convolution.
6. With every effect off, the output equals the input plus padding.
7. The same seed gives identical output; different packets get different fading.
8. An ideal test-only decoder recovers the original file byte for byte over the ideal channel, for several packet sizes and for UTF-8 text.

## Left to the implementer

Internal helper names, how random streams are derived from the seed, and plot styling.

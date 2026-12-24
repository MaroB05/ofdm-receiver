# Transmitter and Channel Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Turn a text file into standard-compliant 802.11a packets and pass them through a configurable indoor channel.

**Architecture:** Small MATLAB functions, one per transmitter block, composed by `tx_packet` and `tx_file`. The channel is a single entry point, `apply_channel`, with one helper per fading mode. WLAN Toolbox appears only in tests, as an independent reference.

**Tech Stack:** MATLAB R2026a, Communications Toolbox, WLAN Toolbox (tests, and `wlanTGnChannel` in the channel), `matlab.unittest`.

**Spec:** `planning/specs/2026-12-24-transmitter-channel-design.md`

## Global Constraints

- 12 Mbit/s only: QPSK, rate 1/2, 48 data bits and 96 coded bits per symbol, 20 MHz sample rate.
- `tx/` may use only `convenc`, `poly2trellis`, `qammod` and `ifft` as library signal-processing functions. No `wlan*` function in `tx/`.
- All bit, symbol and sample vectors are double column vectors. Bytes are `uint8` columns.
- Errors use identifiers `ofdm:config:<field>` or `ofdm:tx:<reason>`.
- Work on branch `feature/tx-channel`. Commit messages carry no Claude or co-author line.
- Code paths in this plan are relative to `code/`; the sample text is `data/input.txt`. Run tests from `code/`: `matlab -batch "run_tests('tName')"`, or `run_tests` for all. A failure gives a non-zero exit code.
- Standard's numbering is 0-based; MATLAB indices are 1-based.

## Review Focus

1. File size an exact multiple of `payloadBytes`: no empty extra packet (Task 5).
2. Bytes 0, 255 and CRLF in the file: preserved unchanged (Task 5).
3. Missing or empty input file: a clear error, not an empty waveform (Task 5).
4. Calling the channel must not change MATLAB's global random stream (Task 7).
5. Noise off together with fading: finite output and `noiseVar` of 0 (Task 7).

## Files

| File | Responsibility |
|---|---|
| `setup_paths.m`, `run_tests.m` | Add folders to the path; run tests and error on failure |
| `config/default_config.m`, `config/validate_config.m` | Defaults and checks |
| `tx/crc32_ieee.m`, `bytes_to_bits.m`, `scramble_bits.m` | Byte and bit operations |
| `tx/build_data_bits.m`, `build_signal_bits.m` | Field assembly |
| `tx/encode_bits.m`, `interleave_bits.m`, `map_symbols.m` | Coding and mapping |
| `tx/pilot_polarity.m`, `ofdm_modulate.m`, `build_preamble.m` | OFDM |
| `tx/tx_packet.m`, `tx/tx_file.m` | Composition |
| `channel/apply_channel.m`, `fade_static.m`, `fade_tgn.m`, `fade_custom.m` | Channel |
| `tests/t*.m`, `tests/helpers/ideal_decode.m` | Tests |

---

### Task 1: Configuration and test runner

**Interfaces — Produces:**
- `cfg = default_config()` with the fields and defaults in the spec's Configuration table: `cfg.tx.*`, `cfg.ch.*`. `cfg.ch.custom` has fields `delays`, `gainsdB`, `kFactor` set to `[]` and `dopplerHz` set to 0.
- `validate_config(cfg)`: returns nothing, errors on the first invalid field.
- `setup_paths()`; `run_tests(name)` with optional `name`.

- [ ] **Step 1:** Create the branch, commit the spec and this plan (`Add transmitter and channel design and plan`), then create `setup_paths.m`, `run_tests.m` (uses `runtests` with `assertSuccess`), and a multi-line sample `input.txt` that includes one Arabic word in UTF-8.
- [ ] **Step 2: Write `tests/tConfig.m`**

```matlab
testDefaults:  validate_config(default_config()) does not error;
               payloadBytes == 1000; ch.fading == 'tgn'; ch.tgn.model == 'Model-D'
testInvalid (parameterized; expected identifier ofdm:config:<field>):
  tx.payloadBytes = 0, 4092, 10.5            -> payloadBytes
  tx.scramblerSeed = zeros(1,7), [1 0 1]     -> scramblerSeed
  ch.fading = 'rain'                         -> fading
  ch.static.delays = [0 1.5]                 -> static   (fading 'static')
  ch.static.gains of a different length      -> static   (fading 'static')
  ch.tgn.model = 'Model-Z'                   -> tgn      (fading 'tgn')
  ch.custom.delays = []                      -> custom   (fading 'custom')
  ch.padBefore = -1                          -> padBefore
  ch.snrdB = NaN                             -> snrdB
testLimits: payloadBytes = 1 and 4091 both pass
```

- [ ] **Step 3:** Run `run_tests('tConfig')`. Expected: FAIL, functions undefined.
- [ ] **Step 4:** Implement both config functions. Only the active fading mode's fields are checked.
- [ ] **Step 5:** Run again. Expected: PASS. Commit: `Add configuration and test runner`.

### Task 2: Byte and bit operations

**Interfaces — Produces:**
- `fcs = crc32_ieee(bytes)`: 4×1 `uint8`, least significant byte first.
- `bits = bytes_to_bits(bytes)`: bit 0 of each byte first.
- `[out, seq] = scramble_bits(in, seed)`: `seed` is `[x7 x6 x5 x4 x3 x2 x1]`, `seq` is the scrambling sequence.

- [ ] **Step 1: Write `tests/tBits.m`**

```matlab
testCrcCheckValue: crc32_ieee(uint8('123456789')') == uint8([0x26 0x39 0xF4 0xCB]')
testBitOrder:      bytes_to_bits(uint8([1;128])) == [1 0 0 0 0 0 0 0 0 0 0 0 0 0 0 1]'
testScramblerAllOnes: seq for zeros(127,1), seed ones(1,7) equals std 17.3.5.4:
  '0000111011110010110010010000001000100110001011101011011000001100' ...
  '110101001110011110110100001010101111101001010001101110001111111'
testScramblerAnnexG: seed [1 0 1 1 1 0 1] starts '01101100000110011010100111001111'
testScramblerSeedOrder: seed [1 1 0 0 0 0 0] starts '1100110101001110'
testScramblerInverse: scrambling twice with one seed returns the input
```

Do not test the CRC against std Table G.1: its printed FCS (da 57 99 ed) is not the CRC-32 of its 96 message bytes, which is 67 33 21 b6.

The seed-order test is essential: the Annex G seed is a palindrome and cannot detect a reversed register.

- [ ] **Step 2:** Run `run_tests('tBits')`. Expected: FAIL.
- [ ] **Step 3:** Implement. Scrambler per step: `b = xor(x7, x4)`, output `in xor b`, shift `b` into x1. CRC: reflected polynomial `0xEDB88320`, initial value and final XOR `0xFFFFFFFF`.
- [ ] **Step 4:** Run. Expected: PASS. Commit: `Add CRC-32, bit ordering and scrambler`.

### Task 3: Field assembly, coding and mapping

**Interfaces**
- Consumes: Task 2 functions.
- Produces:
  - `[bits, nSym] = build_data_bits(psdu, seed)`: scrambled DATA bits with zeroed tail.
  - `bits = build_signal_bits(lengthBytes, rateBits)`: 24×1; `rateBits` defaults to `[0 1 0 1]`.
  - `coded = encode_bits(bits)`; `out = interleave_bits(coded, nCbps, nBpsc)` for whole symbols.
  - `syms = map_symbols(bits, nBpsc)`: 1 = BPSK, 2 = QPSK.

- [ ] **Step 1: Write `tests/tCoding.m`**

```matlab
testDataLength: PSDU of 5, 104, 1004, 4095 bytes -> nSym 2, 18, 168, 683; numel(bits) == 48*nSym
testTailZeroed: for a 104-byte PSDU, bits(16+832+(1:6)) are all 0
testPadScrambled: pad bits equal the scrambler sequence at those positions
testSignalAnnexG (rateBits [1 0 1 1], length 100):
  build_signal_bits -> '101100010011000000000000'                          % Table G.7
  encode_bits       -> '110100011010000100000010001111100111000000000000'  % Table G.8
  interleave_bits(...,48,1)
                    -> '100101001101000000010100100000110010010010010100'  % Table G.9
testSignal12Mbps: build_signal_bits(104) -> '010100001011000001000000'      % parity bit 17 = 1
testInterleaverQpsk: matches wlanBCCInterleave(bits,'Non-HT',96) for 3 random symbols
testQpskMap: [0 0 0 1 1 0 1 1]' -> [-1-1j; -1+1j; 1-1j; 1+1j]/sqrt(2)
testBpskMap: [0 1]' -> [-1; 1]
```

- [ ] **Step 2:** Run `run_tests('tCoding')`. Expected: FAIL.
- [ ] **Step 3:** Implement using std eq. 11–13 and 15–17, and `poly2trellis(7,[133 171])`. QPSK uses `qammod(bits,4,[1 0 3 2],InputType='bit',UnitAveragePower=true)`; the default Gray order is wrong for 802.11.
- [ ] **Step 4:** Run. Expected: PASS. Commit: `Add DATA and SIGNAL assembly, coding and mapping`.

### Task 4: OFDM modulation and preamble

**Interfaces — Produces:**
- `p = pilot_polarity(n)`: polarity for 0-based symbol index `n` (vector allowed), period 127.
- `x = ofdm_modulate(syms48, n)`: `syms48` is 48×K, `n` is 1×K; returns 80K×1.
- `[x, ref] = build_preamble()`: 320×1; `ref.ltfFreq` is 64×1 in FFT bin order, `ref.ltfTime` is 64×1, for the receiver to reuse.

- [ ] **Step 1: Write `tests/tOfdm.m`**

```matlab
testPolarity: pilot_polarity(0:7) == [1 1 1 1 -1 -1 -1 1]; pilot_polarity(127) == pilot_polarity(0)
testCarriers: fft of the last 64 samples of a symbol gives syms48 on -26:26 without 0, +-7, +-21,
              in ascending order; pilots [1 1 1 -1]*polarity at [-21 -7 7 21]; all other bins < 1e-12
testCyclicPrefix: x(1:16) == x(65:80)
testStfAnnexG: x(1:4)' rounds to [0.046+0.046j, -0.132+0.002j, -0.013-0.079j, 0.143-0.013j]
testStfPeriodic: x(1:144) == x(17:160)
testLtfAnnexG: x(193:196).' rounds to [0.156, -0.005-0.120j, 0.040-0.111j, 0.097+0.083j]
testLtfStructure: x(193:256) == x(257:320); x(161:192) == x(225:256)
```

Compare Annex G values with an absolute tolerance of 0.0006 on each real and imaginary part. Table G.3 has two misprinted signs (entries 2 and 15 disagree with their own repeats at 18 and 31); the values above are the correct ones.

- [ ] **Step 2:** Run `run_tests('tOfdm')`. Expected: FAIL.
- [ ] **Step 3:** Implement. Sequences come from std eq. 6, 8, 24 and 25, entered from the rendered pages because copied text loses minus signs.
- [ ] **Step 4:** Run. Expected: PASS. Commit: `Add OFDM modulation and preamble`.

### Task 5: Packet and file transmitter

**Interfaces**
- Consumes: Tasks 2–4.
- Produces:
  - `[x, info] = tx_packet(payload, seed)`: `payload` is `uint8`, 1–4091 bytes. `info` has `psdu`, `psduBits`, `dataBits`, `codedBits`, `symbols` (48×nSym), `nSym`.
  - `packets = tx_file(txCfg)`: struct array with `x`, `info`, `payload`.
  - `[payload, crcOk] = ideal_decode(x)` in `tests/helpers/`: assumes perfect timing and no impairment, and reads the length from SIGNAL.

- [ ] **Step 1: Write `tests/tTransmitter.m`**

```matlab
testAgainstToolbox (payload 1, 100, 1000, 4091 random bytes):
  ref = wlanWaveformGenerator(info.psduBits, wlanNonHTConfig('MCS',2,'PSDULength',n+4), ...
        'WindowTransitionTime',0,'ScramblerInitialization',96);
  x from seed [1 1 0 0 0 0 0]; max(abs(x*64/sqrt(52) - ref)) < 1e-10
testLengths: payload 1, 100, 1000, 4091 -> numel(x) 560, 1840, 13840, 55040
testRoundTrip (payloadBytes 1, 7, 100, 1000): concatenated decoded payloads equal the bytes of
  a file holding UTF-8 Arabic text, CRLF, and all byte values 0:255; every crcOk is true
testExactMultiple: 200-byte file, payloadBytes 100 -> 2 packets
testShortLast: 201-byte file, payloadBytes 100 -> 3 packets, last payload 1 byte
testMissingFile -> ofdm:tx:fileNotFound;  testEmptyFile -> ofdm:tx:emptyFile
testPayloadTooLong: tx_packet of 4092 bytes -> ofdm:tx:payloadSize
testCrcDetectsError: ideal_decode returns crcOk false after one data symbol is replaced by zeros
```

- [ ] **Step 2:** Run `run_tests('tTransmitter')`. Expected: FAIL.
- [ ] **Step 3:** Implement. The decoder uses `vitdec` in `'trunc'` mode, because scrambled pad bits follow the tail and the encoder does not end in the zero state.
- [ ] **Step 4:** Run. Expected: PASS. Commit: `Add packet and file transmitter`.

### Task 6: Fading helpers

**Interfaces — Produces**, all taking a column `x` and returning `[y, fade]`:
- `fade_static(x, s)`, `fade_tgn(x, t, seed)`, `fade_custom(x, c, seed)`; `s`, `t`, `c` are the matching `cfg.ch` sub-structs.
- `fade` has `filterDelay` (samples), `pathDelays` (seconds), `pathGains` (samples × paths, or 1 × paths for static), `filterCoefficients` (paths × taps).
- Each helper appends enough zeros to flush the channel. `numel(y) = numel(x) + max(delays)` for static, and `numel(x) + size(filterCoefficients,2) - 1` for the others.

- [ ] **Step 1: Write `tests/tFading.m`**

```matlab
testStaticIsConvolution: delays [0 3 7], gains [1 0.5j 0.25] -> y equals conv(x,h) within 1e-12
testStaticSingleTap: delays 0, gains 1 -> y == x
testReconstruct (tgn Model-B, custom two-path): sum over p of
  pathGains(:,p).*filter(filterCoefficients(p,:),1,xPadded) equals y within 1e-12
testFilterDelay: Model-A -> 0; Models B to F -> 7
testSeed (tgn, custom): same seed gives identical y; different seeds differ
testUnitGain (Model-B, 300 seeds, x = ones(200,1)): mean output power between 0.8 and 1.2
testRician: custom, one path, kFactor 1e6, dopplerHz 0 -> abs(pathGains) within 0.01 of 1
```

- [ ] **Step 2:** Run `run_tests('tFading')`. Expected: FAIL.
- [ ] **Step 3:** Implement. TGn uses 20 MHz, 5.25 GHz and `LargeScaleFadingEffect` `'None'`. Both statistical modes use `RandomStream='mt19937ar with seed'` and read delay and coefficients from `info(obj)`.
- [ ] **Step 4:** Run. Expected: PASS. Commit: `Add static, TGn and custom fading`.

### Task 7: Channel module

**Interfaces**
- Consumes: Task 6 helpers.
- Produces: `[rx, truth] = apply_channel(x, ch, packetIndex)`. `truth` has `packetStart` (1-based, `padBefore + filterDelay + 1`), `cfoHz`, `snrdB`, `noiseVar`, `pathDelays`, `pathGains`, `filterDelay`.
- Order: pad → fading → CFO → AWGN.

- [ ] **Step 1: Write `tests/tChannel.m`**

```matlab
testAllOff: fading 'none', cfoHz 0, snrdB Inf -> rx == [zeros(100,1); x; zeros(100,1)]
testTiming (padBefore 0, 1, 57): rx(truth.packetStart) is the first packet sample
testCfo (50e3, -50e3, 625e3): rx equals the padded x times exp(1j*2*pi*cfo*n/20e6), n from 0, within 1e-9
testSnr (0, 10, 25 dB; 1000-byte packet): 10*log10(mean(abs(x).^2)/mean(abs(rx-clean).^2))
  within 0.1 dB, averaged over 10 packet indices
testSnrIgnoresFading: noiseVar is identical for fading 'none' and 'tgn'
testRepeatable: same ch and packetIndex -> identical rx
testNewFadingPerPacket: packetIndex 1 and 2 -> different pathGains
testNoiseFadingIndependent: changing snrdB leaves pathGains unchanged
testGlobalStreamUntouched: rng state is the same before and after the call
testNoNoiseWithFading: snrdB Inf, fading 'tgn' -> all finite, noiseVar == 0
testCombinedStart: tgn Model-D, padBefore 100 -> packetStart == 108
```

- [ ] **Step 2:** Run `run_tests('tChannel')`. Expected: FAIL.
- [ ] **Step 3:** Implement. Use `RandStream('Threefry','Seed',ch.seed)` with substream `2*packetIndex-1` to draw the fading seed and `2*packetIndex` for noise. Call `awgn(y, snrdB, 10*log10(Ps), stream)` with `Ps = mean(abs(x).^2)`; skip it when `snrdB` is `Inf`.
- [ ] **Step 4:** Run. Expected: PASS. Commit: `Add configurable channel module`.

### Task 8: End-to-end check

- [ ] **Step 1: Write `tests/tEndToEnd.m`**

```matlab
testFileIdealChannel (payloadBytes 50, 1000): tx_file(input.txt) -> apply_channel with every effect
  off -> take samples from truth.packetStart -> ideal_decode -> bytes equal the original file
testDefaultConfigRuns: the full default configuration gives finite rx for every packet
```

- [ ] **Step 2:** Run `run_tests('tEndToEnd')`, and fix any integration fault it shows in the task that owns the code. Expected: PASS.
- [ ] **Step 3:** Run the full suite with `run_tests`. Expected: 0 failures.
- [ ] **Step 4:** Commit: `Add end-to-end transmitter and channel test`.

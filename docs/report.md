# Synchronized 802.11a OFDM Receiver

CIE 478 – Advanced Wireless Communication Systems, Fall 2026

**Marwan Ragaa**, ID 202200776 · **Ahmed Essam**, ID 202301992

**Contents:** [1 Summary](#1-summary) · [2 Architecture](#2-architecture) · [3 Algorithms](#3-algorithms) ·
[4 Phase I tests](#4-phase-i-algorithm-tests) · [5 Integrated receiver](#5-phase-ii-integrated-receiver) ·
[6 Fixed point](#6-phase-iii-fixed-point) · [7 Design decisions](#7-design-decisions) · [8 Limitations](#8-limitations) ·
[9 Reproducing the results](#9-reproducing-the-results)

## 1 Summary

- **Detection** missed 0.2% of packets at 2 dB and none of 1000 at 3 dB. It gave one false alarm in 10^8 noise samples.
- **CFO** is recovered over about ±600 kHz. The RMSE after both stages is 2.0 kHz at 10 dB.
- **Data** is error-free in every system test up to ±600 kHz, including multipath.
- **BER** in AWGN is 4.5e-5 at 5 dB, with no errors in 1.6 million bits at 6 dB.
- **12-bit fixed point** matches floating point in detection, timing, CFO and BER.
- **Main loss:** estimating the channel costs about 2.4 dB. Synchronization costs almost nothing.

The receiver is written in MATLAB R2026a and follows the IEEE 802.11a frame. All synchronization algorithms are our own code. SNR is per
time sample throughout.

## 2 Architecture

```mermaid
flowchart LR
  A[Received samples] --> B[STF detection] --> C[Coarse CFO] --> D[LTF timing] --> E[Fine CFO] --> F[CFO compensation]
  F --> G[CP removal and FFT] --> H[Channel estimate] --> I[Pilot phase and equalizer] --> J[Soft Viterbi] --> K[Descramble and CRC]
  F --> L[CP timing] -->|FFT up to 3 samples earlier| G
```

| Step | Module in `code/rx` | Main settings (`rx_config.m`) |
|---|---|---|
| STF detection | `stf_detect.m` | Window L = 32, threshold 0.3 for 16 samples in a row |
| Coarse CFO | `coarse_cfo.m` | 96 products |
| LTF timing | `ltf_timing.m` | Search 60 to 260 samples after detection |
| Fine CFO | `fine_cfo.m` | 64 products, from the first LTF symbol |
| CFO compensation | `compensate_cfo.m` | NCO with a sine table in fixed point |
| CP timing | `cp_timing.m` | 4 symbols, ±8 samples; moves the FFT up to 3 samples earlier |
| Channel estimate | `channel_estimate.m` | Average of two LTF symbols |
| Pilot phase, equalizer | `pilot_phase.m`, `equalize_symbol.m` | Line fit over the packet, zero-forcing (ZF) |
| Data recovery | `recover_data.m`, `decode_symbols.m` | FFT starts 3 samples early, plus the CP timing correction |

LTF correlation sets the packet timing. CP timing then refines the FFT position, but only towards an earlier start.

| Signal parameter | Value |
|---|---|
| Sampling rate, FFT size, cyclic prefix | 20 MHz, 64, 16 samples |
| Active subcarriers | 48 data and 4 pilots |
| Modulation and coding | QPSK, rate 1/2 convolutional code, 12 Mbit/s |
| Preamble | STF: 10 repetitions of 16 samples. LTF: 32-sample guard, then 2 symbols of 64 |

## 3 Algorithms

**STF detection.** The STF repeats every N = 16 samples, so with a window of L samples:

$$P(d)=\sum_{m=0}^{L-1} r^*(d+m)\,r(d+m+N),\qquad M(d)=\frac{|P(d)|^2}{E_1(d)\,E_2(d)}$$

E1 and E2 are the energies of the two windows. Requiring M(d) > 0.3 for 16 samples in a row uses the plateau instead of a single
peak. Windows with almost no energy are skipped, so silence never causes a division by zero.

**CFO.** A frequency offset rotates repeated samples by a phase proportional to their spacing:

$$\hat f_{coarse}=\frac{f_s}{2\pi\cdot 16}\arg P(d),\qquad \hat f_{fine}=\frac{f_s}{2\pi\cdot 64}\arg P_{LTF}(d)$$

The ranges are ±625 kHz and ±156.25 kHz. The fine stage corrects what the coarse stage leaves.

**LTF timing.** The received signal is correlated with the known long symbol. Adding the correlation powers at d and d + 64 makes the
first of the two identical symbols the only maximum.

**CP timing.** Each cyclic prefix (CP) equals the end of its symbol, so the correlation at a lag of 64 peaks at every symbol boundary.
If the peak is earlier than the LTF timing, the FFT starts earlier by the same amount, up to 3 samples. It never starts later, which could
reach the next symbol.

**Channel estimate and equalizer.** On the 52 active subcarriers:

$$\hat H[k]=\frac{Y_1[k]+Y_2[k]}{2X[k]},\qquad \hat S[k]=\frac{Y[k]}{\hat H[k]}\,e^{-j\phi}$$

φ is the common phase from the four pilots. Each soft bit is weighted by the squared channel magnitude before Viterbi decoding.

**Inputs, outputs and limits.** Each algorithm is a separate module. The limits are the ones we observed in sections 4 to 6.

| Module | Input | Output | Observed limits |
|---|---|---|---|
| STF detection | Received samples | Found or not, start index, M(d) | Unreliable below 2 dB; the start is approximate |
| Coarse CFO | 112 STF samples | CFO in Hz | Wraps by 1250 kHz beyond ±625 kHz; usable to about ±600 kHz with noise |
| CFO compensation | Samples, CFO | Corrected samples | Assumes a constant CFO during the packet |
| LTF timing | Samples, search range | Start of the first LTF symbol | Follows the strongest path: up to 8 samples late in Model-F |
| Fine CFO | Samples, LTF start | Remaining CFO in Hz | Range ±156.25 kHz, so it cannot repair a wrapped coarse estimate |
| CP timing | Samples, expected boundary | Offset of −8 to 8 samples, metric | Needs averaging: 95% within 1 sample at 4 dB with 4 symbols |
| Channel estimate | Two LTF symbols | 52 subcarrier gains | Its noise costs about 2.4 dB; assumes a fixed channel during the packet |
| Equalizer and pilots | FFT output, gains | Symbols, weights | Assumes the remaining phase grows linearly |
| Data recovery | Symbols, weights | Payload, CRC result | QPSK rate 1/2 only |

## 4 Phase I: algorithm tests

We tested at three levels, in this order:

1. **Each algorithm alone,** with a signal whose timing, CFO and channel are known, so the expected output is known exactly.
2. **Accuracy in noise,** over 300 to 1000 packets per point, or 10^8 samples for false alarms.
3. **The complete receiver** (section 5), then again in fixed point on the same packets and noise (section 6).

Tests with known answers are in `code/tests`: `tReceiver` (20), `tNoise` (9), `tFixedPoint` (8) and `tSystem` (all cases of section 5.1).
All pass. As a check on the tests themselves, we planted 23 bugs in copies of the receiver, and the tests caught every one. Pass limits marked * are our own, because the brief gives none.

| Algorithm | Condition | Expected | Result |
|---|---|---|---|
| STF detection | Clean packet; all zeros | Found; not found | Pass |
| STF detection | 5 dB, 1000 packets | At most 1% missed* | Pass |
| STF detection | 10^6 samples of noise | No detection* | Pass |
| STF detection | 24-sample piece of the STF | Ignored, no plateau | Pass, 200 of 200 |
| Coarse CFO | 0, −600, −100, +250, +600 kHz, no noise | Exact | Pass, error < 1e-6 Hz |
| Coarse CFO | ±700 kHz, outside the range | Wraps by 1250 kHz | Pass, reads ∓550 kHz |
| Coarse CFO | 10 dB, 500 packets | RMSE ≤ 10 kHz* | Pass |
| Coarse compensation | 200 and ±600 kHz, no noise | Residual near zero | Pass, below 1 Hz |
| LTF timing | 57-sample offset | Exact, second symbol 64 later | Pass |
| LTF timing | 5 dB, 500 packets | Exact in ≥ 99%* | Pass |
| Fine CFO | 0, +40, ±150 kHz, no noise | Exact | Pass, error < 1e-6 Hz |
| Fine CFO | Noise placed in the guard interval | No effect | Pass, error < 1 Hz |
| Fine CFO | 10 dB | Better than coarse, RMSE < 3 kHz* | Pass |
| CP timing | Boundary moved by 3 samples | Offset found | Pass |
| CP timing | 5 dB, 500 packets | Within 1 sample in ≥ 95%* | Pass |
| LTF and CP timing | Full receiver, 8 dB, 200 packets | Agree within 3 samples* | Pass |
| LTF and CP timing | Stronger second path, 5 samples late | FFT moved earlier, packet decoded | Pass |
| FFT window | Delays of 0, 3, 7, 12, 16 samples | 17 − D valid positions | Pass |
| Channel estimate | Known 3-path channel, no noise | Exact | Pass, error < 1e-10 |
| Equalizer | Multipath, no noise; then 20 dB | Matches transmitted; EVM < 15%* | Pass, 11% at 20 dB |

### 4.1 STF detection

![Detection and timing metrics on one packet](sync_signals.png)

*Figure 1. One packet at 10 dB with 100 kHz CFO. Left: the STF metric rises to a plateau and crosses the threshold. Detection comes slightly early
because the window looks ahead. Right: the LTF metric
peaks at the first long symbol, 192 samples after the packet starts.*

![Missed detections and false alarms](sweep_detection.png)

*Figure 2. Left: missed packets, 1000 per point. Right: false alarms over 10^8 samples of noise.*

| Threshold | 0 dB | 1 dB | 2 dB | 3 dB | 4 dB | 5 dB | 6 dB | False alarms per noise sample |
|---|---|---|---|---|---|---|---|---|
| 0.2 | 1.9% | 0 | 0 | 0 | 0 | 0 | 0 | 2.7e-6 |
| **0.3** | 33% | 6.8% | 0.2% | 0 | 0 | 0 | 0 | 1e-8 (one event) |
| 0.4 | 87% | 57% | 22% | 2.2% | 0 | 0 | 0 | None seen, below 3e-8 (95% bound) |
| 0.5 | 99.5% | 95% | 82% | 39% | 7.0% | 0.2% | 0 | None seen, below 3e-8 |
| 0.6 | 100% | 100% | 99% | 94% | 68% | 21% | 1.4% | None seen, below 3e-8 |

A threshold of 0.3 detects packets about 1.5 dB lower than 0.4. Its false alarms stay rare: one in 2 × 10^8 samples over two runs, or about
one per 10 seconds of continuous noise. The [decision matrix](decision_matrix.md) compares it with other windows and thresholds.

### 4.2 CFO estimation

![CFO accuracy](sweep_cfo.png)

*Figure 3. Random CFO within ±500 kHz, known timing, 1000 packets per point.*

| SNR (dB) | RMSE after coarse | Worst coarse error | RMSE after fine |
|---|---|---|---|
| 0 | 16.6 kHz | 84 kHz | 7.8 kHz |
| 4 | 7.8 kHz | 29 kHz | 4.3 kHz |
| 10 | 3.0 kHz | 11 kHz | 2.0 kHz |
| 20 | 0.82 kHz | 3.1 kHz | 0.61 kHz |

The fine stage improves every point, and the coarse error always stays inside its 156.25 kHz range.

### 4.3 Timing

![CP and LTF timing](sweep_timing.png)

*Figure 4. Left: CP timing in AWGN, 1000 packets per point. Right: LTF timing in fading, 500 packets per model.*

LTF timing was exact in all 300 packets tested at 0 dB and at 5 dB. CP timing with 4 symbols is within one sample in 69, 95, 99 and
100% of packets at 0, 4, 6 and 10 dB.

In fading, the LTF peak follows the strongest path, which can arrive after the first one:

| TGn model, 20 dB | Exact | Latest | FFT too late, LTF alone | FFT too late, with CP correction | Packets failed |
|---|---|---|---|---|---|
| D | 49% | 4 samples | 0.2% | 0 | 0 of 500 |
| F | 52% | 8 samples | 5.6% | 4.0% | 0 of 500 |

"Too late" means the FFT runs into the next symbol. The CP correction reduces this but does not remove it, and it did not change the number
of failed packets measurably in any fading model we tried.

### 4.4 CP, delay spread and FFT window

![CP metric and valid FFT positions](phase1_timing.png)

*Figure 5. Left: the CP metric peaks at each symbol boundary. Right: symbol error against the FFT start position.*

A path delayed by D samples spreads the previous symbol into the first D samples of the 16-sample CP. If the FFT starts s samples
after the CP begins:

- **s < D:** the window still contains the previous symbol, which causes inter-symbol interference.
- **D ≤ s ≤ 16:** the window holds one full period of the current symbol only.
- **s > 16:** the window runs into the next symbol.

This leaves 17 − D valid positions, and none once D exceeds 16. For example, D = 7 allows 7 to 16, which is 10 positions. Starting
before s = 16 only adds a fixed phase to each subcarrier. The channel estimate has the same phase, so the equalizer removes it.

The receiver uses s = 13. With exact timing it tolerates delays up to 13 samples, and it leaves room for LTF timing up to 3 samples
late. The CP correction can lower s to 10, which still covers delays up to 10 samples. Fine CFO does not use this early start, because the brief requires it to begin at the first LTF symbol.

### 4.5 Channel estimate and equalizer

![Estimated and true channel](channel_response.png)

*Figure 6. Channel estimate for one packet at 20 dB. Three static paths with delays of 0, 3 and 7 samples and gains of 1, 0.5 and 0.25.*

![Channel estimate error, EVM and constellation](phase1_channel.png)

*Figure 7. Channel error in a separate three-path channel, EVM after equalization, and one packet at 15 dB. 300 packets per point.*

| SNR (dB) | Channel MSE, one LTF symbol | Average of two | EVM |
|---|---|---|---|
| 0 | 0.81 | 0.40 | Not measured |
| 5 | 0.26 | 0.13 | 71% |
| 10 | 0.081 | 0.040 | 37% |
| 15 | 0.026 | 0.013 | 20% |
| 20 | 0.0081 | 0.0040 | 11% |
| 25 | 0.0026 | 0.0013 | 6.4% |

Averaging the two symbols halves the error (3 dB), as expected for independent noise.

![ZF and MMSE](sweep_equalizer.png)

*Figure 8. ZF and MMSE in static multipath, 150 packets of 200 bytes per point.*

ZF and MMSE gave identical bit errors from 1 to 5 dB. For QPSK, MMSE only rescales each symbol, and the decoder weight cancels that
scaling. ZF is used because it needs no noise estimate.

## 5 Phase II: integrated receiver

### 5.1 System tests

100 packets of 100 bytes per case (`run_system_tests(100)`). PER is the share of packets that fail the CRC. Every case has limits in the
script and all pass. The limits are ours: no failures and exact timing without noise; at most 1% failures with noise; CFO RMSE at most
3 kHz at 10 dB and 3.8 kHz at 8 dB.

| Test | Conditions | Expected | CFO RMSE | Timing error (samples) | PER | BER |
|---|---|---|---|---|---|---|
| 1 Ideal | No impairment | No errors | < 1 Hz | 0 | 0 | 0 |
| 2 AWGN | 8 dB | No failures | 2.8 kHz | 0 | 0 | 0 |
| 3 Timing | 537 samples | Exact timing, no errors | < 1 Hz | 0 | 0 | 0 |
| 4 CFO | +200 kHz | CFO removed, no errors | < 1 Hz | 0 | 0 | 0 |
| 5 Timing + CFO | 537 samples, −310 kHz | No errors | < 1 Hz | 0 | 0 | 0 |
| 6 AWGN + timing + CFO | 8 dB, 537 samples, −310 kHz | No failures | 2.4 kHz | 0 | 0 | 0 |
| 7a Near the limit | ±600 kHz, 10 dB | Works | 2.1–2.2 kHz | 0 | 0 | 0 |
| 7b Near the limit | +620 kHz, 10 dB | About 5% wrap | 331 kHz | −15 to 15 | 0.07 | 3.5e-2 |
| 7c At the limit | +625 kHz, 10 dB | About half wrap | 830 kHz | −24 to 15 | 0.44 | 2.2e-1 |
| 8 Multipath | Static channel, +100 kHz, no noise | No errors | < 1 Hz | 0 | 0 | 0 |

Close to 625 kHz, noise pushes the coarse phase past 180 degrees. The estimate is then wrong by 1250 kHz, which the fine stage cannot
correct. The usable range is therefore about ±600 kHz.

### 5.2 Constellations

![Transmitted and received constellations](constellation_tx_rx.png)

*Figure 9. Transmitted and received symbols, one packet per case. Without noise the received points lie exactly under the markers.*

![Constellation after each receiver step](constellation_steps.png)

*Figure 10. The same symbols after each receiver step.*

Before synchronization the symbols form a cloud. Correct timing and CFO turn it into a ring, because the early FFT start rotates each
subcarrier differently. The equalizer removes that rotation, and the pilots remove the phase left by the remaining CFO.

### 5.3 BER

Conditions: AWGN, 100 kHz CFO, 200-byte packets; 200 packets per point up to 4 dB and 1000 above. Two reference curves use the same
packets and noise. "Perfect sync" is given the true timing and CFO but still estimates the channel. "Known channel and sync" is also given
the true channel.

![BER against SNR](ber.png)

*Figure 11. BER after Viterbi decoding. Hollow points are 95% upper bounds where no error occurred.*

| SNR (dB) | Bits | Bit errors | BER | Fixed 12-bit errors | Fixed 12-bit BER | Perfect sync BER | Known channel BER | Packets lost |
|---|---|---|---|---|---|---|---|---|
| 1 | 291,200 | 91,857 | 3.2e-1 | 91,868 | 3.2e-1 | 3.2e-1 | 1.3e-2 | 18 of 200 |
| 2 | 318,400 | 42,626 | 1.3e-1 | 42,541 | 1.3e-1 | 1.3e-1 | 4.6e-4 | 1 of 200 |
| 3 | 320,000 | 6,515 | 2.0e-2 | 6,471 | 2.0e-2 | 2.0e-2 | 5.6e-5 | 0 |
| 4 | 320,000 | 699 | 2.2e-3 | 697 | 2.2e-3 | 2.0e-3 | < 9.4e-6 | 0 |
| 5 | 1,600,000 | 72 | 4.5e-5 | 72 | 4.5e-5 | 5.6e-5 | < 1.9e-6 | 0 |
| 6 | 1,600,000 | 0 | < 1.9e-6 | 0 | < 1.9e-6 | < 1.9e-6 | < 1.9e-6 | 0 |
| 7 | 1,600,000 | 0 | < 1.9e-6 | 0 | < 1.9e-6 | < 1.9e-6 | < 1.9e-6 | 0 |

The bit counts are for the receiver; lost packets are left out of them and of the BER. The references used 320,000 bits per point up to
4 dB and 1,600,000 above.

- **Synchronization costs almost nothing.** The receiver follows the perfect-sync curve. It loses packets only at 1 and 2 dB, where most
  decoded packets contain errors anyway.
- **Channel estimation is the main loss.** At a BER of 1e-3 it costs about 2.4 dB. Averaging two noisy LTF symbols explains about 1.8 dB
  of that, because the estimate adds half of the noise power again.
- **Accuracy.** Viterbi errors come in bursts, so the points with few errors and the bounds (3/N, which assumes independent bits) are
  approximate.
- **Packet length.** The receiver is given the length here and in section 5.1, so every packet has a known bit count. Reading it from the
  SIGNAL field instead gave the same number of failed packets at every SNR from 1 to 5 dB (200 packets each).

## 6 Phase III: fixed point

### 6.1 Formats

Signed two's complement, round to nearest, saturate on overflow (`fx_config.m`). [W, F] means W bits with F fractional bits.

| Signal | Format | Reason |
|---|---|---|
| Samples, LTF reference, sine table, threshold | [12, 11] | 62 dB signal-to-quantization ratio, far above the channel SNR |
| Correlator products | [16, 14] | Range ±2 |
| Accumulators | [20, 11] | Range ±256. With an input RMS of 0.25, 96 products sum to about 6 |
| Squared magnitudes, energy products | [32, 22] | Range ±512 |
| CP metric | [12, 11] | A ratio from 0 to 1 |
| CORDIC x, y and angle | [16, 13] | Range ±4 covers ±π and the CORDIC gain; input scaled by a power of two first |
| NCO phase | 24 bits | See 6.2 |

Fixed point covers the received samples, all correlations (STF, both CFO stages, LTF and CP), the detection decision, the CFO angle, the
NCO and the CFO compensation. The FFT, channel estimate, equalizer, pilot fit and Viterbi decoder stay in floating point by choice.
The input gain is ideal except in 6.5. None of 408,000 input values clipped at 4 dB.

### 6.2 Block sizes

| Block | Analysis | Measured | Chosen |
|---|---|---|---|
| CORDIC iterations | Error about the last rotation angle | 10: 430 Hz, 12: 153 Hz, 14: 83 Hz, 16: 83 Hz (worst coarse CFO error) | 14 |
| Sine table address, b bits | 6.02b − 5.2 dB: 43, 55 and 67 dB for 8, 10 and 12 bits | 43.0, 54.7 and 63.9 dB | 10 |
| NCO phase, b bits | Half a step, 20 MHz / 2^(b+1) | From the formula: 9.5 Hz (20 bits), 0.6 Hz (24 bits) | 24 |

Beyond 14 iterations the 16-bit angle word limits the CORDIC. Beyond 12 address bits the 12-bit samples limit the compensation.

### 6.3 Quantization at each stage

![Quantization noise at each stage](fixed_stages.png)

*Figure 12. Signal-to-quantization ratio against word length, 50 packets at 20 dB SNR, compared with unquantized samples.*

| W | Input | STF correlation | After CFO correction | LTF correlation | Channel estimate | Equalized symbols |
|---|---|---|---|---|---|---|
| 4 | 14 dB | 24 dB | 11 dB | 30 dB | 15 dB | 11 dB |
| 8 | 38 dB | 49 dB | 35 dB | 51 dB | 39 dB | 34 dB |
| **12** | 62 dB | 73 dB | 48 dB | 75 dB | 49 dB | 53 dB |
| 16 | 86 dB | 97 dB | 49 dB | 80 dB | 49 dB | 55 dB |

Each extra bit adds about 6 dB until the sine table takes over near 49 dB. Part of that error is a constant phase, which the equalizer
removes. At 12 bits every stage is at least 28 dB better than a 20 dB channel.

### 6.4 Detection, timing, CFO and BER

![Detection and timing against word length](fixed_sync.png)

*Figure 13. Missed packets and timing accuracy against word length, 500 packets per point.*

| W | Missed at 0 / 1 / 2 dB | LTF exact, 0 dB | CP within 1 sample, 4 dB | CFO RMSE after fine, 10 dB | BER, 4 dB | Packets failed, 4 dB |
|---|---|---|---|---|---|---|
| 4 | 20 / 4.0 / 0% | 100% | 67% | 3.2 kHz | 1.6e-2 | 73% |
| 5 | 44 / 9.2 / 1.2% | 100% | 91% | 2.4 kHz | 2.7e-3 | 27% |
| 6 | 42 / 9.8 / 0.4% | 100% | 97% | 2.5 kHz | 1.2e-3 | 18% |
| 8 | 35 / 7.6 / 0.4% | 100% | 98% | 2.0 kHz | 1.2e-3 | 18% |
| **12** | 36 / 7.6 / 0.2% | 100% | 98% | 1.9 kHz | 1.1e-3 | 17% |
| 16 | 36 / 7.6 / 0.2% | 100% | 98% | 1.9 kHz | 1.1e-3 | 17% |
| Floating point | 36 / 7.6 / 0.2% | 100% | 97% | 1.9 kHz | 1.1e-3 | 17% |

The last two columns use 60 packets. No setting gave a false alarm in 10^7 noise samples. From 8 bits upward every result is close to
floating point, and below 6 bits CP timing and BER get worse. We use 12 bits to tolerate a weaker input (6.5).

### 6.5 Input gain error

![Packet failures against input gain error](fixed_gain.png)

With 60 packets per point at 6 dB SNR, 8 bits decode every packet for gain errors from -18 to +3 dB, and 12 bits from -33 to +3 dB. For weak
inputs the correlator products lose resolution. They scale with the square of the input, so 4 extra bits give about 12 dB of input range.
At +6 dB, 75% of packets fail for both word lengths, although only 0.4% of input values clip: the squared-magnitude format (range ±512)
saturates and LTF timing can pick the wrong symbol. Eight more integer bits there removed the failures in a 12-packet check; this change is not adopted.

## 7 Design decisions

The alternatives, weights and scores are in the [decision matrix](decision_matrix.md).

| Decision | Choice | Main reason |
|---|---|---|
| STF window and threshold | L = 32, 0.3 | Fewest failures at low SNR with rare false alarms |
| Coarse CFO window | 96 products | 6.4 kHz RMSE at 5 dB, tolerates late detection |
| LTF timing | Sum at d and d + 64 | Exact in all trials; a single peak picks the wrong symbol about half the time |
| CP timing | 4 symbols; earlier only, up to 3 samples | Fits in an ACK; cannot reach the next symbol |
| Equalizer | ZF | Same BER as MMSE, no noise estimate |
| Pilot phase | Line fit over the packet | No errors at 5 dB, against a BER of 3.1e-3 per symbol |
| Word length | 12 bits | Matches floating point with margin |

## 8 Limitations

- Detection is unreliable below 2 dB, and very weak signals need gain control first. The optional AGC is not implemented, and the 12-bit receiver fails if the input is 6 dB too strong.
- In long-delay fading the LTF timing can be more than 3 samples late, which lets in interference from the next symbol.
- The CP timing correction removes only part of that error.
- In fixed point, accumulators saturate on the final sum, not at each step.
- Sample-clock offset is not modelled. The receiver handles one packet per buffer at one data rate.

## 9 Reproducing the results

Run from `code/` after `setup_paths`:

| Results | Command |
|---|---|
| All tests | `run_tests` |
| Detector comparison | `run_window_study(L)` for L = 16, 32, 64; `run_window_study('receiver')` |
| Figures 1, 6 | `run_signal_plots` |
| Figures 2, 3, 4, 8 | `run_phase1_sweeps` |
| Figures 5, 7 | `run_phase1_plots(300)` |
| System tests | `run_system_tests(100)` |
| Figures 9, 10 | `run_constellations` |
| Figure 11 | `run_ber(1:4, 3.2e5, 12)` for 1 to 4 dB, `run_ber(5:7, 1.6e6, 12)` for 5 to 7 dB; one call `run_ber(1:7, 1.6e6, 12)` draws all points |
| Length from SIGNAL | `run_length_check` |
| Figures 12, 13 and block sizes | `run_fixed_studies` |
| Word length and decision matrix | `run_studies(300)` |

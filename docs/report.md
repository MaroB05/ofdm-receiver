# Synchronized 802.11a OFDM Receiver

CIE 478, Fall 2026. QPSK, rate 1/2 (12 Mbit/s), 20 MHz sampling, MATLAB R2026a.

**Contents:** [1 Summary](#1-summary) · [2 Architecture](#2-architecture) · [3 Algorithms](#3-algorithms) ·
[4 Phase I tests](#4-phase-i-algorithm-tests) · [5 Integrated receiver](#5-phase-ii-integrated-receiver) ·
[6 Fixed point](#6-phase-iii-fixed-point) · [7 Design decisions](#7-design-decisions) · [8 Limitations](#8-limitations) ·
[9 Reproducing the results](#9-reproducing-the-results)

## 1 Summary

- **Detection** missed none of 1000 packets at 4 dB and above, and gave no false alarm in 10^8 noise samples. It is unreliable below 3 dB.
- **CFO** is recovered over about ±600 kHz. The RMSE after both stages is 2.0 kHz at 10 dB.
- **Data** is error-free in every system test up to ±600 kHz, including multipath.
- **BER** in AWGN is 4.5e-5 at 5 dB, with no errors in 1.6 million bits at 6 dB.
- **12-bit fixed point** gives almost the same BER as floating point.

SNR is per time sample throughout.

## 2 Architecture

```mermaid
flowchart LR
  A[Received samples] --> B[STF detection] --> C[Coarse CFO] --> D[LTF timing] --> E[Fine CFO] --> F[CFO compensation]
  F --> G[CP removal and FFT] --> H[Channel estimate] --> I[Pilot phase and equalizer] --> J[Soft Viterbi] --> K[Descramble and CRC]
  F -.-> L[CP timing check]
```

| Step | Module in `code/rx` | Main settings (`rx_config.m`) |
|---|---|---|
| STF detection | `stf_detect.m` | Window L = 32, threshold 0.4 for 16 samples in a row |
| Coarse CFO | `coarse_cfo.m` | 96 products |
| LTF timing | `ltf_timing.m` | Search 60 to 260 samples after detection |
| Fine CFO | `fine_cfo.m` | 64 products, from the first LTF symbol |
| CFO compensation | `compensate_cfo.m` | NCO with a sine table in fixed point |
| CP timing | `cp_timing.m` | 4 symbols, ±8 samples |
| Channel estimate | `channel_estimate.m` | Average of two LTF symbols |
| Pilot phase, equalizer | `pilot_phase.m`, `equalize_symbol.m` | Line fit over the packet, zero-forcing (ZF) |
| Data recovery | `recover_data.m`, `decode_symbols.m` | FFT starts 3 samples early |

LTF correlation sets the timing. CP timing is computed only as a check; its result is not used to correct anything.

## 3 Algorithms

**STF detection.** The STF repeats every N = 16 samples, so with a window of L samples:

$$P(d)=\sum_{m=0}^{L-1} r^*(d+m)\,r(d+m+N),\qquad M(d)=\frac{|P(d)|^2}{E_1(d)\,E_2(d)}$$

E1 and E2 are the energies of the two windows. Requiring M(d) > 0.4 for 16 samples in a row uses the plateau instead of a single
peak. Windows with almost no energy are skipped, so silence never causes a division by zero.

**CFO.** A frequency offset rotates repeated samples by a phase proportional to their spacing:

$$\hat f_{coarse}=\frac{f_s}{2\pi\cdot 16}\arg P(d),\qquad \hat f_{fine}=\frac{f_s}{2\pi\cdot 64}\arg P_{LTF}(d)$$

The ranges are ±625 kHz and ±156.25 kHz. The fine stage corrects what the coarse stage leaves.

**LTF timing.** The received signal is correlated with the known long symbol. Adding the correlation powers at d and d + 64 makes the
first of the two identical symbols the only maximum.

**CP timing.** Each cyclic prefix (CP) equals the end of its symbol, so the correlation at a lag of 64 peaks at every symbol boundary.

**Channel estimate and equalizer.** On the 52 active subcarriers:

$$\hat H[k]=\frac{Y_1[k]+Y_2[k]}{2X[k]},\qquad \hat S[k]=\frac{Y[k]}{\hat H[k]}\,e^{-j\phi}$$

φ is the common phase from the four pilots. Each soft bit is weighted by the squared channel magnitude before Viterbi decoding.

## 4 Phase I: algorithm tests

Unit tests with known answers are in `code/tests/tReceiver.m`; all 19 pass. The accuracy sweeps come from `run_phase1_plots` and
`run_phase1_sweeps`. Pass limits marked * are our own, because the brief gives none.

| Algorithm | Condition | Expected | Result |
|---|---|---|---|
| STF detection | Clean packet; all zeros | Found; not found | Pass |
| Coarse CFO | 0, −600, −100, +250, +600 kHz, no noise | Exact | Pass, error < 1e-6 Hz |
| Coarse CFO | ±700 kHz, outside the range | Wraps by 1250 kHz | Pass, reads ∓550 kHz |
| Coarse compensation | 200 and ±600 kHz, no noise | Residual near zero | Pass, below 1 Hz |
| LTF timing | 57-sample offset | Exact, second symbol 64 later | Pass |
| Fine CFO | 0, +40, ±150 kHz, no noise | Exact | Pass, error < 1e-6 Hz |
| Fine CFO | Noise placed in the guard interval | No effect | Pass, error < 1 Hz |
| Fine CFO | 10 dB | Better than coarse, RMSE < 3 kHz* | Pass |
| CP timing | Boundary moved by 3 samples | Offset found | Pass |
| FFT window | Delays of 0, 3, 7, 12, 16 samples | 17 − D valid positions | Pass |
| Channel estimate | Known 3-path channel, no noise | Exact | Pass, error < 1e-10 |
| Equalizer | Multipath, no noise; then 20 dB | Matches transmitted; EVM < 15%* | Pass, 11% at 20 dB |

### 4.1 STF detection

![Missed detections and false alarms](sweep_detection.png)

*Figure 1. Left: missed packets, 1000 per point. Right: false alarms over 10^8 samples of noise.*

| Threshold | 0 dB | 1 dB | 2 dB | 3 dB | 4 dB | 5 dB | 6 dB | False alarms per noise sample |
|---|---|---|---|---|---|---|---|---|
| 0.2 | 1.9% | 0 | 0 | 0 | 0 | 0 | 0 | 2.7e-6 |
| 0.3 | 33% | 6.8% | 0.2% | 0 | 0 | 0 | 0 | 1e-8 (one event) |
| **0.4** | 87% | 57% | 22% | 2.2% | 0 | 0 | 0 | None seen, below 3e-8 (95% bound) |
| 0.5 | 99.5% | 95% | 82% | 39% | 7.0% | 0.2% | 0 | None seen, below 3e-8 |
| 0.6 | 100% | 100% | 99% | 94% | 68% | 21% | 1.4% | None seen, below 3e-8 |

Of these thresholds, 0.4 is the lowest with no false alarm. A threshold of 0.3 would work about 1.5 dB lower, at a higher false-alarm risk.

### 4.2 CFO estimation

![CFO accuracy](sweep_cfo.png)

*Figure 2. Random CFO within ±500 kHz, known timing, 1000 packets per point.*

| SNR (dB) | RMSE after coarse | Worst coarse error | RMSE after fine |
|---|---|---|---|
| 0 | 16.6 kHz | 84 kHz | 7.8 kHz |
| 4 | 7.8 kHz | 29 kHz | 4.3 kHz |
| 10 | 3.0 kHz | 11 kHz | 2.0 kHz |
| 20 | 0.82 kHz | 3.1 kHz | 0.61 kHz |

The fine stage improves every point, and the coarse error always stays inside its 156.25 kHz range.

### 4.3 Timing

![CP and LTF timing](sweep_timing.png)

*Figure 3. Left: CP timing in AWGN, 1000 packets per point. Right: LTF timing in fading, 500 packets per model.*

LTF timing was exact in all 150 packets tested at 0 dB and at 5 dB. CP timing with 4 symbols is within one sample in 69, 95, 99 and
100% of packets at 0, 4, 6 and 10 dB.

In fading, the LTF peak follows the strongest path, which can arrive after the first one:

| TGn model, 20 dB | Exact | Latest | More than 3 samples late | Packets failed |
|---|---|---|---|---|
| D | 49% | 4 samples | 0.2% | 0 of 500 |
| F | 52% | 8 samples | 5.6% | 0 of 500 |

### 4.4 CP, delay spread and FFT window

![CP metric and valid FFT positions](phase1_timing.png)

*Figure 4. Left: the CP metric peaks at each symbol boundary. Right: symbol error against the FFT start position.*

A path delayed by D samples spreads the previous symbol into the first D samples of the 16-sample CP. If the FFT starts s samples
after the CP begins:

- **s < D:** the window still contains the previous symbol, which causes inter-symbol interference.
- **D ≤ s ≤ 16:** the window holds one full period of the current symbol only.
- **s > 16:** the window runs into the next symbol.

This leaves 17 − D valid positions, and none once D exceeds 16. For example, D = 7 allows 7 to 16, which is 10 positions. Starting
before s = 16 only adds a fixed phase to each subcarrier. The channel estimate has the same phase, so the equalizer removes it.

The receiver uses s = 13. With exact timing it tolerates delays up to 13 samples, and it leaves room for LTF timing up to 3 samples
late. Fine CFO does not use this early start, because the brief requires it to begin at the first LTF symbol.

### 4.5 Channel estimate and equalizer

![Channel estimate error, EVM and constellation](phase1_channel.png)

*Figure 5. Channel error, EVM after equalization, and one packet at 15 dB. 300 packets per point.*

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

*Figure 6. ZF and MMSE in static multipath, 150 packets of 200 bytes per point.*

ZF and MMSE gave identical bit errors from 1 to 5 dB. For QPSK, MMSE only rescales each symbol, and the decoder weight cancels that
scaling. ZF is used because it needs no noise estimate.

## 5 Phase II: integrated receiver

### 5.1 System tests

100 packets of 100 bytes per case (`run_system_tests(100)`). PER is the share of packets that fail the CRC.

| Test | Conditions | Expected | CFO RMSE | Timing error (samples) | PER | BER |
|---|---|---|---|---|---|---|
| 1 Ideal | No impairment | No errors | < 1 Hz | 0 | 0 | 0 |
| 2 AWGN | 8 dB | No failures | 2.8 kHz | 0 | 0 | 0 |
| 3 Timing | 537 samples | Exact timing, no errors | < 1 Hz | 0 | 0 | 0 |
| 4 CFO | +200 kHz | CFO removed, no errors | < 1 Hz | 0 | 0 | 0 |
| 5 Timing + CFO | 537 samples, −310 kHz | No errors | < 1 Hz | 0 | 0 | 0 |
| 6 AWGN + timing + CFO | 8 dB, 537 samples, −310 kHz | No failures | 2.4 kHz | 0 | 0 | 0 |
| 7a Near the limit | ±600 kHz, 10 dB | Works | 2.1–2.2 kHz | 0 | 0 | 0 |
| 7b Near the limit | +620 kHz, 10 dB | Some wrap-around | 306 kHz | −24 to 15 | 0.06 | 3.0e-2 |
| 7c At the limit | +625 kHz, 10 dB | About half wrap | 858 kHz | −24 to 15 | 0.47 | 2.3e-1 |
| 8 Multipath | Static channel, +100 kHz, no noise | No errors | < 1 Hz | 0 | 0 | 0 |

Close to 625 kHz, noise pushes the coarse phase past 180 degrees. The estimate is then wrong by 1250 kHz, which the fine stage cannot
correct. The usable range is therefore about ±600 kHz.

### 5.2 Constellations

![Transmitted and received constellations](constellation_tx_rx.png)

*Figure 7. Transmitted and received symbols, one packet per case. Without noise the received points lie exactly under the markers.*

![Constellation after each receiver step](constellation_steps.png)

*Figure 8. The same symbols after each receiver step.*

Before synchronization the symbols form a cloud. Correct timing and CFO turn it into a ring, because the early FFT start rotates each
subcarrier differently. The equalizer removes that rotation, and the pilots remove the phase left by the remaining CFO.

### 5.3 BER

Conditions: AWGN, 100 kHz CFO, 200-byte packets; 200 packets per point up to 4 dB and 1000 above. "Perfect sync" is given the true
timing and CFO but still estimates the channel.

![BER against SNR](ber.png)

*Figure 9. BER after Viterbi decoding. Hollow points are 95% upper bounds where no error occurred.*

| SNR (dB) | Bits | Bit errors | BER | Perfect sync BER | Fixed 12-bit errors | Fixed 12-bit BER | Packets lost |
|---|---|---|---|---|---|---|---|
| 2 | 228,800 | 30,054 | 1.3e-1 | 1.3e-1 | 30,045 | 1.3e-1 | 57 of 200 |
| 3 | 308,800 | 6,223 | 2.0e-2 | 2.0e-2 | 6,143 | 2.0e-2 | 7 of 200 |
| 4 | 320,000 | 699 | 2.2e-3 | 2.0e-3 | 705 | 2.2e-3 | 0 |
| 5 | 1,600,000 | 72 | 4.5e-5 | 5.6e-5 | 72 | 4.5e-5 | 0 |
| 6 | 1,600,000 | 0 | < 1.9e-6 | < 1.9e-6 | 0 | < 1.9e-6 | 0 |
| 7 | 1,600,000 | 0 | < 1.9e-6 | < 1.9e-6 | 0 | < 1.9e-6 | 0 |

- **Synchronization costs almost no BER.** At low SNR the cost is lost packets, which are counted separately and left out of the BER.
- **Channel estimation is the main loss.** A separate check with a perfectly known channel gave 7e-4 at 2 dB, about 3 dB better. That
  check is not part of the repository.
- **Accuracy.** Viterbi errors come in bursts, so the 5 dB point and the bounds (3/N, which assumes independent bits) are approximate.

## 6 Phase III: fixed point

Signed two's complement, round to nearest, saturate on overflow (`fx_config.m`). [W, F] means W bits with F fractional bits.

| Signal | Format | Reason |
|---|---|---|
| Samples, LTF reference, sine table | [12, 11] | About 62 dB signal-to-quantization ratio, far above the channel SNR |
| Correlator products | [16, 14] | Two integer bits |
| Accumulators | [20, 11] | Eight integer bits hold 128 unit-magnitude terms |
| NCO phase | 24 bits | 1.2 Hz frequency step |
| Sine table address | 10 bits | 1024 entries |
| CORDIC | 14 iterations | Phase estimate for both CFO stages |

The input is scaled to an RMS of 0.25 by an ideal gain. None of 408,000 input values clipped at 4 dB.

Effect of word length (AWGN 4 dB, 30 packets per row):

| W | BER | Packets failed | CFO RMSE |
|---|---|---|---|
| 4 | 1.8e-2 | 73% | 5.5 kHz |
| 5 | 5.5e-3 | 30% | 5.2 kHz |
| 6 | 1.7e-3 | 27% | 5.2 kHz |
| 8 | 2.5e-3 | 20% | 5.1 kHz |
| 10 | 2.2e-3 | 23% | 5.1 kHz |
| **12** | 2.2e-3 | 23% | 5.1 kHz |
| 16 | 2.2e-3 | 23% | 5.1 kHz |
| Floating point | 2.2e-3 | 23% | 5.1 kHz |

From 10 bits upward the results match floating point. The two extra bits in W = 12 leave room for gain error.

**Still in full precision:** the products inside the LTF correlation, the detection threshold comparison, the arithmetic inside the
CORDIC, and all of CP timing. The FFT, channel estimate, equalizer, pilot fit and Viterbi decoder stay in floating point by choice.

## 7 Design decisions

The alternatives, weights and scores are in the [decision matrix](decision_matrix.md).

| Decision | Choice | Main reason |
|---|---|---|
| STF window and threshold | L = 32, 0.4 | Large false-alarm margin, reliable from 4 dB |
| Coarse CFO window | 96 products | 6.6 kHz RMSE at 5 dB, tolerates late detection |
| LTF timing | Sum at d and d + 64 | Exact in all trials; a single peak picks the wrong symbol about half the time |
| CP timing | 4 symbols | Fits in short packets |
| Equalizer | ZF | Same BER as MMSE, no noise estimate |
| Pilot phase | Line fit over the packet | No errors at 5 dB, against 3.8e-3 per symbol |
| Word length | 12 bits | Matches floating point with margin |

## 8 Limitations

- Detection is unreliable below 3 dB, and very weak signals need gain control first. The gain is ideal; the optional AGC is not implemented.
- In long-delay fading the LTF timing can be more than 3 samples late, which lets in interference from the next symbol.
- The CP timing result is not used to correct the LTF timing.
- Part of the fixed-point path still uses full precision (section 6), and its accumulators saturate only on the final sum.
- The effect of word length on detection and timing has not been measured.
- Sample-clock offset is not modelled. The receiver handles one packet per buffer at one data rate.

## 9 Reproducing the results

Run from `code/` after `setup_paths`:

| Results | Command |
|---|---|
| Unit tests | `run_tests('tReceiver')` |
| Figures 1, 2, 3, 6 | `run_phase1_sweeps` |
| Figures 4, 5 | `run_phase1_plots(300)` |
| System tests | `run_system_tests(100)` |
| Figures 7, 8 | `run_constellations` |
| Figure 9 | `run_ber(2:4, 3.2e5, 12)` for 2 to 4 dB, `run_ber(5:7, 1.6e6, 12)` for 5 to 7 dB; one call `run_ber(2:7, 1.6e6, 12)` draws all points |
| Word length and decision matrix | `run_studies(150)` |

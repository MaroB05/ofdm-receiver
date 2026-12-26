# Synchronized OFDM Receiver: Requirements and Acceptance Criteria

CIE 478, Fall 2026. Sources: the project brief (`docs/CIE_478_Project_Fall_2026.pdf`, cited as "brief §x") and IEEE Std 802.11a-1999 (`docs/802.11a.pdf`, cited as "std x").

**How to read the criteria**

- **[B]** is required by the brief.
- **[P]** is a proposed pass mark. The brief sets almost no numeric thresholds, so these are ours to change.
- **G1, G2, ...** refer to the [gaps](#7-gaps-and-unclear-points).

## 1. Overview

| Item | Value |
|---|---|
| Goal | Design, implement and evaluate a synchronized 802.11a-style OFDM receiver, then study its fixed-point behaviour |
| Marks | 20, plus up to 2 bonus (AGC) |
| Group size | 2–3 students |
| Workflow | Develop → Unit test → Validate → Integrate → System test |

**Receiver chain (brief §3):** STF packet detection → coarse CFO → LTF packet timing → fine CFO → CP symbol timing → CP removal and FFT → LTF channel estimation → equalization → demapping and Viterbi decoding.

| Phase | Content | Depends on |
|---|---|---|
| 0 (implied, G1) | Transmitter, channel and impairment models | – |
| I | Tasks 1–7, each built and tested independently | 0 |
| II | Integration, 7 system tests, BER vs SNR | I |
| III | Fixed-point conversion and evaluation | II |
| Throughout | Engineering decision matrix, technical report | I–III |
| Bonus | AGC | I, then II |

**Marks**

| Component | Marks |
|---|---|
| Engineering decision matrix and justification | 5 |
| Independent algorithm development and testing | 4 |
| Fixed-point implementation and evaluation | 4 |
| Floating-point receiver implementation | 3 |
| Receiver integration and system-level testing | 3 |
| Technical report and documentation | 1 |

The decision matrix is the largest single item. Record alternatives and measurements for it from Task 1 onward.

## 2. General requirements

- [B] Synchronization algorithms are written by the group. Ready-made receivers and built-in synchronization blocks are not permitted.
- [B] Library functions are allowed for operations such as FFT/IFFT, modulation/demodulation and Viterbi decoding.
- [B] The code is modular, documented and supported by independent tests.
- [B] Parameters the brief leaves out come from the standard.

**Tools (decided): MATLAB**, developed on R2026a.

| Use | Functions |
|---|---|
| Allowed library functions | `fft`/`ifft`, `convenc`, `vitdec`, `poly2trellis(7,[133 171])`, `qammod`/`qamdemod` |
| Fixed-point | `fi`, `fimath` |
| Transmitter cross-check, tests only | `wlanWaveformGenerator` with `wlanNonHTConfig('MCS',2)` (12 Mbit/s) |
| **Not permitted in the receiver** | WLAN Toolbox synchronization and receiver functions, such as `wlanPacketDetect`, `wlanCoarseCFOEstimate`, `wlanFineCFOEstimate`, `wlanSymbolTimingEstimate` and `wlanNonHTDataRecover` |

**Key parameters from the standard**

| Parameter | Value | Source |
|---|---|---|
| Sample rate | 20 MHz | brief §4.2 |
| FFT size / CP length | 64 / 16 samples | brief §4.5 |
| Subcarriers | 48 data + 4 pilots (±7, ±21), DC null, spacing 312.5 kHz | std Table 79, 17.3.5.8 |
| STF | 10 × 16 = 160 samples | std 17.3.3 |
| LTF | 32-sample guard + 2 × 64 = 160 samples | std 17.3.3 |
| Ideal positions from packet start (0-based) | LTF guard 160, first LTF symbol 192, second 256, SIGNAL 320, DATA 400 | derived |
| **Modulation and coding (decided)** | **QPSK, rate 1/2 (12 Mbit/s)**: 96 coded and 48 data bits per symbol; RATE bits 0101 | std Tables 78, 80 |
| QPSK mapping | b0 → I, b1 → Q; 0 → −1, 1 → +1; scaled by 1/√2 | std Tables 81, 83 |
| Convolutional code | constraint length 7, generators 133 and 171 (octal), output A first, no puncturing | std 17.3.5.5 |
| Interleaver | block of 96 bits per symbol (s = 1) | std 17.3.5.6 |
| Scrambler | x⁷ + x⁴ + 1; tail bits reset to zero after scrambling | std 17.3.5.4 |
| IFFT mapping (0-based; add 1 in MATLAB) | carriers 1..26 → bins 1..26; −26..−1 → bins 38..63 | std Figure 109 |

## 3. Phase 0: Test signal generation (implied)

Every test needs a signal with known ground truth, so this comes first.

- [P] The preamble, SIGNAL symbol and scrambler reproduce the std Annex G worked example to its printed precision. Allow for Annex G's optional time windowing at section edges.
- [P] The QPSK rate 1/2 DATA path is checked against the standard's equations and tables, a noiseless round trip, and a WLAN Toolbox waveform with the same bits, scrambler seed and no windowing (after matching the amplitude scale). Annex G's DATA symbols use 16-QAM rate 3/4, so they cannot be compared directly.
- [P] The channel model applies integer timing offset, CFO, AWGN at a set SNR, and multipath, each switchable on its own.
- [P] Measured SNR is within 0.1 dB of the requested value, with signal power measured over the packet only.
- [P] Random seeds are fixed and results are repeatable.

## 4. Phase I: Independent algorithms

**Criteria common to every task [B]:** inputs and outputs are defined; the algorithm is a separate, clearly identified module; tests use controlled signals with known ground truth; output is compared with the expected result; test conditions, expected results, actual results and limitations are documented.

### Task 1: STF packet detection (brief §4.1)

Implement P(d), E₁(d), E₂(d) and M(d) = |P|²/(E₁E₂) with lag N = 16.

- [ ] [B] M(d) follows the brief's formula.
- [ ] [B] Zero or very low energy input is handled safely. [P] All-zero input gives no NaN/Inf and no detection.
- [ ] [B] Detection uses the plateau, not only a sharp peak. [P] M(d) must stay above threshold for a set number of consecutive samples.
- [ ] [B] Window length L and the threshold are selected and justified.
- [ ] [B] Tested without noise. [P] The plateau is 145 − L samples long and the detected position falls on it.
- [ ] [B] Tested under AWGN at several SNRs, with missed and false detections reported.
- [ ] [B] Noise-only tests report the achieved false-alarm probability.
- [ ] [P] Missed detection ≤ 1% at SNR ≥ 5 dB; no false alarm in 10⁶ noise-only samples.

Starting point for the justification: on noise alone, P(M > η) ≈ (1 − η)^(L−1) per sample. On the STF, M averages about 0.26, 0.58 and 0.83 at 0, 5 and 10 dB. In a quick simulation with L = 32 and 16 consecutive samples required, a threshold of 0.4 missed 0 of 3000 packets at 5 dB but 87% at 0 dB. A threshold of 0.5 missed 0.4% at 5 dB.

### Task 2: Coarse CFO (brief §4.2)

Estimate Δf = f_s/(2π·16) · arg P(d), then derotate.

- [ ] [B] Tested with zero, positive and negative CFO, and with values within and near ±625 kHz.
- [ ] [B] The sign and magnitude are correct. [P] Noiseless error < 1 Hz inside the range.
- [ ] [B] Tested under AWGN at several SNRs. [P] RMSE ≤ 10 kHz at 10 dB.
- [ ] [B] Compensation reduces the residual CFO, shown by measuring it before and after.
- [ ] [B] Behaviour outside the range is demonstrated. [P] The estimate aliases by 1250 kHz; for example, +700 kHz reads as −550 kHz.

### Task 3: LTF packet timing (brief §4.3)

Correlate the received signal with the known 64-sample LTF, built by IFFT from the sequence in std 17.3.3.

- [ ] [B] The reference uses the standard's sequence and subcarrier mapping. [P] It matches std Annex G.
- [ ] [B] The first 64-sample LTF symbol is located.
- [ ] [B] The second LTF symbol is verified to start 64 samples after the first.
- [ ] [B] Tested with known timing offsets. [P] Zero sample error without noise.
- [ ] [B] Evaluated under AWGN, with timing errors and limitations reported. [P] ≥ 99% exact at SNR ≥ 5 dB.
- [ ] [B] Tested independently of the complete receiver.
- [ ] [P] Tested with residual CFO at the level Task 2 leaves behind.

### Task 4: Fine CFO (brief §4.4)

Estimate the residual CFO as f_s/(2π·64) · arg P_LTF(d).

- [ ] [B] Correlation starts at the first LTF symbol, not at the guard interval.
- [ ] [B] The residual after Task 2 is verified to be within ±156.25 kHz.
- [ ] [B] Tested with zero, positive and negative residual CFO. [P] Noiseless error < 1 Hz.
- [ ] [B] Accuracy evaluated under AWGN. [P] RMSE ≤ 3 kHz at 10 dB.
- [ ] [B] Fine compensation further reduces the residual CFO.
- [ ] [B] The combined coarse and fine process is tested. [P] The total estimate equals coarse + fine.

### Task 5: CP symbol timing (brief §4.5)

Compute P_CP(d) over 16 samples at lag 64.

- [ ] [B] Developed independently and tested with known symbol boundaries. [P] Noiseless peaks repeat every 80 samples.
- [ ] [B] The timing metric is shown over the valid timing region.
- [ ] [B] The effect of AWGN is evaluated. [P] Timing error distribution is reported for one symbol and for several averaged symbols; with 4 symbols, within 1 sample in ≥ 95% of packets at 5 dB.
- [ ] [B] The effect of channel delay spread on the valid FFT window is investigated.
- [ ] [B] Valid FFT window positions are determined and tested for the chosen channels, and their relationship to the CP and delay spread is explained.
- [ ] [B] CP timing is not the only method used for initial packet timing.

Expected result: with maximum channel delay D samples, the FFT may start D to 16 samples after the CP begins, giving 17 − D valid positions. An early start adds a phase ramp across subcarriers. It cancels only if the LTF and data use the same offset.

### Task 6: Channel estimation and equalization (brief §4.6)

Estimate Ĥ[k] = Y[k]/X[k] from the LTF, then equalize the data symbols.

- [ ] [B] Estimated on active subcarriers only (X[k] ≠ 0).
- [ ] [B] Verified against a known channel response. [P] Noiseless error < 10⁻¹⁰ relative.
- [ ] [B] Estimation error evaluated under AWGN. [P] MSE vs SNR is reported; averaging the two LTF symbols improves it by about 3 dB.
- [ ] [B] Frequency-domain equalization is implemented and the chosen method justified (for example ZF or MMSE).
- [ ] [B] Equalized symbols are compared with the transmitted ones. [P] Reported as constellation plots and EVM.

### Task 7: Data recovery (brief §4.7)

Demap subcarriers and Viterbi-decode, using QPSK rate 1/2 (12 Mbit/s). See G2.

- [ ] [B] Demapping and Viterbi decoding are implemented (library functions allowed) and tested by the group.
- [ ] [B] Recovered bits match under ideal conditions. [P] Zero bit errors.
- [ ] [B] Recovered bits are verified under the specified impairments. [P] Zero errors for noiseless impairment cases within the CFO range.
- [ ] [P] Deinterleaving and descrambling each invert their transmitter counterparts, and descrambling is tested against std Annex G. No depuncturing is needed at rate 1/2.

## 5. Phase II: Integration and system tests

### 5.1 Integration (brief §5)

- [ ] [B] The receiver follows the chain in brief §3.
- [ ] [B] Each module works with the output of the one before it.
- [ ] [B] Timing estimates are consistent across stages. [P] LTF and CP timing agree within 3 samples at 8 dB in AWGN.
- [ ] [B] Coarse and fine CFO compensation work together.
- [ ] [B] Channel estimation and equalization use correctly synchronized symbols.
- [ ] [B] The receiver recovers the transmitted data.

### 5.2 Required system tests (brief §5.1)

| # | Condition [B] | Proposed pass mark [P] |
|---|---|---|
| 1 | Ideal channel | 0 bit errors |
| 2 | AWGN | BER follows the reference curve with a stated loss |
| 3 | Timing offset only | 0 bit errors, exact timing |
| 4 | CFO only | 0 bit errors |
| 5 | Timing offset + CFO | 0 bit errors |
| 6 | AWGN + timing offset + CFO | BER loss against test 2 is reported |
| 7 | CFO near ±625 kHz | Works up to a stated margin; wrap-around failures are measured and explained |
| 8 | Multipath (extra, G4) | 0 errors without noise when the delay fits in the CP |

- [ ] [B] Each test documents the conditions, expected behaviour, actual synchronization and data results, and errors or limitations.

### 5.3 BER vs SNR (brief §5.2)

- [ ] [B] Includes a BER vs SNR plot, transmitted bits and bit errors at each point, simulation conditions, and a discussion.
- [ ] [B] Enough bits are sent for meaningful estimates. [P] At least 100 bit errors per point, or a stated bit limit.
- [ ] [B] A point with zero errors is reported as an upper confidence bound, never as BER = 0. [P] At 95% confidence the bound is about 3/N for N independent bits.

## 6. Phase III and remaining work

### 6.1 Fixed-point (brief §6)

- [ ] [B] Fixed-point covers received samples, correlations and accumulators, CFO phase estimation, NCO phasor generation and compensation, and other operations the group selects. The FFT may stay floating-point.
- [ ] [B] Word lengths and fractional bits are selected, and justified by both analysis and experiment.
- [ ] [B] Rounding and overflow handling are specified for each operation.
- [ ] [B] The evaluation covers quantization error, range and overflow, saturation, CFO accuracy, detection and timing, and final BER.
- [ ] [B] Fixed-point is compared with floating-point. [P] Both use the same input samples and noise.
- [ ] [P] A word-length sweep shows where performance breaks down, and the chosen format loses ≤ 0.5 dB at BER 10⁻³.

### 6.2 Engineering decision matrix (brief §7)

- [ ] [B] Each entry gives the problem, alternatives, criteria, relative importance of the criteria, selection, and a justification based on analysis or results.
- [ ] [P] Covers all six topics the brief suggests: STF window and threshold, CFO, LTF timing, CP timing, equalizer, and fixed-point formats.
- [ ] [P] Each entry has at least two real alternatives, weighted scores, and a link to the supporting result.

### 6.3 Deliverables (brief §8)

- [ ] [B] Source code organized into modules
- [ ] [B] Phase I test code and results
- [ ] [B] Integrated test code and results
- [ ] [B] Fixed-point source and evaluation results
- [ ] [B] Engineering decision matrix
- [ ] [B] Concise technical report: architecture, algorithms, test method, results, fixed-point evaluation, decisions
- [ ] [B] Every member is ready to demonstrate and explain the receiver. The discussion affects every component's mark.

### 6.4 Bonus: AGC (brief §10)

- [ ] [B] Separate module placed before packet detection.
- [ ] [B] The power estimation and gain adjustment methods are defined and justified.
- [ ] [B] Tested with different amplitudes, amplitude changes (convergence and response), and zero or very low input.
- [ ] [B] Integrated without disrupting detection or synchronization. [P] Gain is frozen before the LTF.
- [ ] [B] Implementation, independent results and integrated results are submitted.

## 7. Gaps and unclear points

### Ask the instructor

| # | Gap | Why it matters | Default until answered |
|---|---|---|---|
| G1 | No transmitter or channel simulator is mentioned, and no test data is supplied | Nothing can be tested without one | Write our own; validate against Annex G |
| G2 | **Decided:** QPSK rate 1/2. The brief refers to a configuration "defined for the project" but never selects one of the standard's eight rates | Sets the demapper, decoder and BER curve | 12 Mbit/s, one of the three mandatory rates (6, 12, 24; std 17.1). Confirm with the instructor that one rate is enough |
| G3 | No numeric pass marks or SNR ranges | "Reliable" and "sufficient" are subjective | The [P] values in this document |
| G4 | Multipath is needed in Tasks 5 and 6 but missing from the system tests | An AWGN-only system test barely exercises the equalizer | Add test 8 with a fixed channel shorter than the CP |
| G5 | Unclear whether SIGNAL must be decoded and whether scrambling and interleaving are in scope; the chain lists none of them | Changes the size of Task 7 | Keep the full frame; give the receiver the rate and length first, decode SIGNAL later |
| G6 | No deadline, submission method, report length or discussion date | Planning | – |
| G7 | **Language decided:** MATLAB. Still open: whether HDL is expected for Phase III | Size of Phase III | MATLAB fixed-point simulation only |

### Technical points to settle in the design

| # | Point | Proposed handling |
|---|---|---|
| G8 | **Pilots are never mentioned.** About 2 kHz of residual CFO remains after fine correction at 10 dB, rotating the constellation about 3° per symbol. Longer packets would fail | Add pilot phase tracking, as in std 17.3.9.7 step f, and document it as an addition |
| G9 | SNR is undefined: per sample, per subcarrier, or Eb/N0 | Per-sample SNR over the packet; state the conversion to Eb/N0 |
| G10 | BER is undefined: before or after Viterbi, and how undetected packets count | Post-Viterbi payload BER, with packet loss reported separately |
| G11 | The CFO range is written as "≤ 625 kHz", but at exactly ±625 kHz the sign is ambiguous, and noise near the edge causes wrap-around. A 1250 kHz error is beyond what Task 4 can correct | State a usable range with a margin; in test 7, expect occasional failures near the edge |
| G12 | LTF and CP timing can disagree, and the brief does not say which wins | LTF sets the packet timing; CP can only move the FFT earlier, by up to 3 samples |
| G13 | The two LTF symbols are identical, so correlation gives two equal peaks | Pick the first using the 64-sample spacing, for example by summing both correlations |
| G14 | False-alarm probability can be per sample or per noise-only packet | Report both, with the number of trials |
| G15 | The zero-error confidence level is not given, and Viterbi errors come in bursts, so bits are not independent | 95%, with the assumption stated |
| G16 | "Must include relevant operations such as" leaves the mandatory fixed-point list unclear | Treat all four named operations as mandatory |
| G17 | Fractional timing offset and sample clock offset are not mentioned | Out of scope; list as limitations |
| G18 | "Floating-point receiver" (3 marks) and "Independent algorithm development" (4 marks) overlap | Keep code and test evidence separately identifiable |

**Warning about the standard's PDF:** copying or extracting its text drops minus signs and some table rows. Enter the training sequences and tables by eye from the rendered pages, then check them against Annex G.

The [P] figures for Tasks 1–4 and the 2 kHz residual were checked with a short floating-point simulation in AWGN (coarse CFO window 32 samples). The other [P] values are engineering targets that have not been simulated.

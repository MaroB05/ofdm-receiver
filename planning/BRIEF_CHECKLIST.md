# CIE 478 brief: reference checklist

Everything the course brief (`docs/CIE_478_Project_Fall_2026.pdf`) requires, in 129 items. The wording stays close to the brief and none of our own limits are added. **"–" means the brief gives no number.** Our proposed pass marks are in `REQUIREMENTS.md`.

**Status** (26 December 2026): **Done** means the code or evidence is in the repo, **Partly** means some of it is, and **Missing** means it isn't. **Skipped** is the optional AGC bonus. **†** marks a result from a separate check whose script isn't in the repo yet, so a Missing test can still show a result.

| # | Type | What the brief requires | Number in the brief | Where | Status | Result |
|---|---|---|---|---|---|---|
| | | **GRADING** | | | | |
| R1 | Marks | Floating-point receiver implementation | 3.0 (15%) | §9, p10 | – | – |
| R2 | Marks | Independent algorithm development and testing | 4.0 (20%) | §9, p10 | – | – |
| R3 | Marks | Receiver integration and system-level testing | 3.0 (15%) | §9, p10 | – | – |
| R4 | Marks | Fixed-point implementation and evaluation | 4.0 (20%) | §9, p10 | – | – |
| R5 | Marks | Engineering decision matrix and justification | 5.0 (25%) | §9, p10 | – | – |
| R6 | Marks | Technical report and documentation | 1.0 (5%) | §9, p10 | – | – |
| R7 | Marks | Optional bonus: AGC | Up to 2; maximum 22 | §10, p10 | – | – |
| R8 | Marks | Judged on correctness, independent verification, integration quality, engineering reasoning and explaining results; the discussion counts in every component | – | §9, p10 | – | – |
| | | **GENERAL RULES** | | | | |
| G1 | Rule | Group size | 2–3 students | p1 | – | – |
| G2 | Rule | Use the 802.11a supplement for frame structure, parameters and training sequences; the full standard isn't required | – | §1–2, p1 | Done | – |
| G3 | Rule | Write the synchronization algorithms yourselves; no ready-made receivers or built-in synchronization blocks | – | §2, p1 | Done | No built-in synchronization used |
| G4 | Rule | Library functions allowed for FFT/IFFT, modulation/demodulation and Viterbi | – | §2, p1 | Done | Uses `fft` and `vitdec` |
| G5 | Rule | Modular, documented, supported by independent tests | – | §2, p2 | Done | Modular and documented; `tReceiver`, `tNoise`, `tFixedPoint`, `tSystem`. All 23 planted bugs caught |
| G6 | Build | Follow the receiver chain, from STF detection to Viterbi | 9 steps | §3, p2 | Done | All 9 steps; CP timing now moves the FFT earlier when needed |
| | | **EVERY PHASE I ALGORITHM** | | | | |
| A1 | Build | Define inputs and outputs | – | §4, p2 | Done | In each function header |
| A2 | Build | Separate, clearly identified module | – | §4, p2 | Done | – |
| A3 | Test | Independent test cases with known ground truth | – | §4, p2 | Done | Clean and noisy cases for every synchronization algorithm |
| A4 | Test | Compare output with the expected result | – | §4, p2 | Done | Pass/fail limits in `tNoise`; limits are ours |
| A5 | Report | Document conditions, expected results, actual results and limitations | – | §4, p2 | Done | In report sections 4 and 8 |
| | | **TASK 1: STF DETECTION** | | | | |
| 1.1 | Build | Compute P(d), E₁(d), E₂(d) and M(d) = \|P\|²/(E₁E₂) | N = 16 samples | §4.1, p2–3 | Done | Pass: matches the formula to 10⁻¹⁶ † |
| 1.2 | Build | Handle zero or very low energy safely | – | §4.1, p3 | Done | Pass: no NaN, no detection on zeros |
| 1.3 | Build | Should use the plateau, not only a sharp peak | – | §4.1, p3 | Done | Needs 16 samples in a row above threshold |
| 1.4 | Decide | Select and justify window length L | – | §4.1, p3 | Done | L = 32: top score in the decision matrix |
| 1.5 | Decide | Select and justify the threshold | – | §4.1, p3 | Done | 0.3 (was 0.4): fewer failures at 2 to 3 dB, false alarms still rare |
| 1.6 | Test | A packet without noise | – | §4.1, p3 | Done | Pass: detected, 20 samples early |
| 1.7 | Test | AWGN at different SNR values | – | §4.1, p3 | Done | Missed: 33 / 6.8 / 0.2 / 0 / 0% at 0 / 1 / 2 / 3 / 4 dB; plotted |
| 1.8 | Test | Evaluate missed and false detections | – | §4.1, p3 | Done | As 1.7 and 1.9 |
| 1.9 | Test | Noise only; report the achieved false-alarm probability | – | §4.1, p3 | Done | 1 in 2 × 10⁸ samples; below 2.4 × 10⁻⁸ per sample (95% bound); plotted |
| 1.10 | Test | Tell packets from noise and identify the packet region "reliably" | – | §4.1, p3 | Done | Reliable from 2 dB; unreliable below, stated as a limit |
| | | **TASK 2: COARSE CFO** | | | | |
| 2.1 | Build | Estimate from the STF autocorrelation: f_s/(2πN) · arg P(d) | f_s = 20 MHz, N = 16 | §4.2, p3–4 | Done | – |
| 2.2 | Build | Unambiguous range | −625 to +625 kHz | §4.2, p4 | Done | Pass at ±600 kHz; also 624 kHz † |
| 2.3 | Build | Compensate for the estimated CFO | – | §4.2, p4 | Done | – |
| 2.4 | Test | Zero CFO | 0 | §4.2, p4 | Done | Pass: error < 10⁻⁶ Hz |
| 2.5 | Test | Positive CFO | – | §4.2, p4 | Done | Pass: error < 10⁻⁶ Hz |
| 2.6 | Test | Negative CFO | – | §4.2, p4 | Done | Pass: error < 10⁻⁶ Hz |
| 2.7 | Test | CFO within and near the range | Near ±625 kHz | §4.2, p4 | Done | Pass at ±600 kHz. Packets failed: 7% at +620, 44% at +625 (10 dB) |
| 2.8 | Test | AWGN at different SNR values | – | §4.2, p4 | Done | RMSE 16.6 / 7.8 / 3.0 / 0.8 kHz at 0 / 4 / 10 / 20 dB; plotted |
| 2.9 | Test | Correct sign and magnitude | – | §4.2, p4 | Done | Pass |
| 2.10 | Test | Compensation reduces the residual offset | – | §4.2, p4 | Done | Pass: residual < 1 Hz without noise |
| 2.11 | Test | Show behaviour outside the range | Beyond ±625 kHz | §4.2, p4 | Done | Pass: ±700 kHz reads as ∓550 kHz |
| | | **TASK 3: LTF TIMING** | | | | |
| 3.1 | Build | Build the reference by IFFT from the standard's sequence and subcarrier mapping | Clause 17.3.3 | §4.3, p4 | Done | Pass: matches the standard's Annex G |
| 3.2 | Build | Implement the LTF correlation yourselves | – | §4.3, p4 | Done | – |
| 3.3 | Test | Locate the first LTF symbol | 64 samples long | §4.3, p4 | Done | Pass: exact |
| 3.4 | Test | Verify where the second symbol begins | 64 samples after the first | §4.3, p4 | Done | Pass: equal peak 64 samples later |
| 3.5 | Test | Known packet timing offsets | – | §4.3, p4 | Done | Pass: exact at 57; also at 0, 1, 100, 537 † |
| 3.6 | Test | Performance under AWGN | – | §4.3, p4 | Done | 100% exact at 0 and 5 dB; also 10 dB † |
| 3.7 | Report | Timing errors and limitations | – | §4.3, p4 | Done | Fading, 20 dB: up to 4 samples late (Model-D), 8 (Model-F); CP timing corrects part; no packets failed |
| 3.8 | Test | Tested independently of the complete receiver | – | §4.3, p4 | Done | – |
| | | **TASK 4: FINE CFO** | | | | |
| 4.1 | Build | Estimate from the two LTF symbols: f_s/(2π·64) · arg P_LTF(d) | 64 samples | §4.4, p5 | Done | – |
| 4.2 | Build | Correlation "must start at the first 64-sample LTF symbol, not at the preceding guard interval" | – | §4.4, p5 | Done | Pass: fixed 26 Dec 2026 |
| 4.3 | Test | Verify the residual CFO is within range | −156.25 to +156.25 kHz | §4.4, p5 | Done | Pass: worst coarse error 84 kHz at 0 dB, 11 kHz at 10 dB |
| 4.4 | Test | Zero residual CFO | 0 | §4.4, p5 | Done | Pass: error < 10⁻⁶ Hz |
| 4.5 | Test | Positive and negative residual CFO | – | §4.4, p5 | Done | Pass: error < 10⁻⁶ Hz |
| 4.6 | Test | Accuracy under AWGN | – | §4.4, p5 | Done | RMSE after fine 7.8 / 4.3 / 2.0 / 0.6 kHz at 0 / 4 / 10 / 20 dB; plotted |
| 4.7 | Test | Compensation further reduces the residual offset | – | §4.4, p5 | Done | Pass: RMSE 3.0 to 2.0 kHz at 10 dB; better at every SNR tested |
| 4.8 | Test | Coarse and fine combined | – | §4.4, p5 | Done | Pass: total error < 1 Hz without noise |
| | | **TASK 5: CP TIMING** | | | | |
| 5.1 | Build | Compute P_CP(d) at a lag of one symbol | FFT 64, CP 16 samples | §4.5, p5–6 | Done | – |
| 5.2 | Build | Develop the algorithm independently | – | §4.5, p6 | Done | – |
| 5.3 | Test | Known OFDM symbol boundaries | – | §4.5, p6 | Done | Pass: exact |
| 5.4 | Test | Show the metric over the valid timing region | – | §4.5, p6 | Done | Pass: peaks 80 samples apart; plotted |
| 5.5 | Test | Effect of AWGN on timing | – | §4.5, p6 | Done | Within ±1 sample: 69 / 95 / 99 / 100% at 0 / 4 / 6 / 10 dB; plotted |
| 5.6 | Test | Effect of delay spread on the valid FFT window | – | §4.5, p6 | Done | Pass: 17 − D valid positions for a delay of D samples |
| 5.7 | Build | Position the FFT window so delay spread fits in the CP, avoiding inter-symbol interference | – | §4.5, p6 | Done | Pass: 0 errors with a 7-sample delay |
| 5.8 | Test | Determine and test valid FFT positions for your channels | – | §4.5, p6 | Done | Pass: 7-sample delay gives 10 valid positions (7 to 16) |
| 5.9 | Report | Explain how CP, delay spread and FFT positions relate | – | §4.5, p6 | Done | Explained in the report |
| 5.10 | Rule | Should not be the only method for initial packet timing | – | §4.5, p6 | Done | LTF sets the timing |
| | | **TASK 6: CHANNEL AND EQUALIZER** | | | | |
| 6.1 | Build | Estimate Ĥ[k] = Y[k]/X[k] on active subcarriers | Where X[k] ≠ 0 | §4.6, p6 | Done | Pass: 52 subcarriers † |
| 6.2 | Build | Remove the CP and run the FFT after synchronization and CFO compensation | – | §4.6, p6 | Done | – |
| 6.3 | Test | Verify against a known channel response | – | §4.6, p6 | Done | Pass: error < 10⁻¹⁰ |
| 6.4 | Test | Estimation error under AWGN | – | §4.6, p6 | Done | MSE 0.40 / 0.13 / 0.040 / 0.0040 at 0 / 5 / 10 / 20 dB |
| 6.5 | Build | Frequency-domain equalization | – | §4.6, p6 | Done | Zero-forcing. Pass: symbols match without noise |
| 6.6 | Test | Compare equalized with transmitted symbols | – | §4.6, p6 | Done | EVM 71 / 37 / 20 / 11 / 6.4% at 5 / 10 / 15 / 20 / 25 dB; plotted |
| 6.7 | Decide | Choose an equalizer and justify it | – | §4.6, p6 | Done | Zero-forcing: same bit errors as MMSE at 1 to 5 dB, and simpler |
| | | **TASK 7: DATA RECOVERY** | | | | |
| 7.1 | Build | Subcarrier demapping and Viterbi decoding | – | §4.7, p7 | Done | Pass † |
| 7.2 | Build | Use the modulation and coding "defined for the project" and the standard | None named | §4.7, p7 | Done | QPSK, rate 1/2 |
| 7.3 | Test | Complete receiver integrated and tested by the group | – | §4.7, p7 | Done | All receiver tests pass (38 in 4 classes) |
| 7.4 | Test | Recovered bits match under ideal conditions | – | §4.7, p7 | Done | Pass: 0 bit errors |
| 7.5 | Test | Recovered bits verified under the specified impairments | – | §4.7, p7 | Done | Pass: 0 bit errors in 100 packets per case, up to ±600 kHz, and in multipath |
| | | **PHASE II: INTEGRATION** | | | | |
| I1 | Build | Follow the section 3 chain | – | §5, p7 | Done | CP timing result now used |
| I2 | Test | Each module works with the previous module's output | – | §5, p7 | Done | Pass |
| I3 | Test | Timing estimates are consistent across stages | – | §5, p7 | Done | Pass: LTF and CP agree within 3 samples in 200 of 200 packets at 8 dB |
| I4 | Test | Coarse and fine CFO compensation work together | – | §5, p7 | Done | Pass: fine stage lowers the error inside the full receiver at 10 dB |
| I5 | Test | Channel estimation and equalization use correctly synchronized symbols | – | §5, p7 | Done | Pass: equalized symbols match in multipath with CFO, no noise |
| I6 | Test | The receiver recovers the transmitted data | – | §5, p7 | Done | Pass |
| | | **SYSTEM TESTS** | | | | |
| S1 | Test | Ideal channel | – | §5.1, p7 | Done | 0% of packets failed |
| S2 | Test | AWGN channel | – | §5.1, p7 | Done | 0% failed at 8 dB |
| S3 | Test | Timing offset only | – | §5.1, p7 | Done | 0% failed, timing exact |
| S4 | Test | CFO only | – | §5.1, p7 | Done | 0% failed at 200 kHz |
| S5 | Test | Timing offset + CFO | – | §5.1, p7 | Done | 0% failed |
| S6 | Test | AWGN + timing offset + CFO | – | §5.1, p7 | Done | 0% failed at 8 dB |
| S7 | Test | CFO near the coarse estimator's range | Near ±625 kHz | §5.1, p7 | Done | ±600 kHz: 0% failed; +620: 7%; +625: 44% |
| S8 | Report | For each test: conditions, expected behaviour, actual synchronization and data results, errors or limitations | – | §5.1, p7 | Done | In report section 5.1 |
| | | **BER VS SNR** | | | | |
| B1 | Report | BER vs SNR plot | – | §5.2, p8 | Done | Redrawn from MATLAB |
| B2 | Report | Transmitted bits and bit errors at each SNR point | – | §5.2, p8 | Done | 291,200 to 1,600,000 bits per point; error counts in the report |
| B3 | Report | Simulation conditions | – | §5.2, p8 | Done | – |
| B4 | Report | Discussion of performance | – | §5.2, p8 | Done | Synchronization costs little; channel estimation costs about 2.4 dB, measured with `run_ber` |
| B5 | Test | "Sufficient" bits for meaningful estimates | – | §5.2, p8 | Done | 72 errors in 1.6 million bits at 5 dB; none at 6 and 7 dB |
| B6 | Report | With no errors, report a statistical upper bound, never exactly zero | Confidence level not given | §5.2, p8 | Done | 95% bound: below 1.9 × 10⁻⁶ at 6 and 7 dB |
| | | **PHASE III: FIXED-POINT** | | | | |
| F1 | Build | Received complex samples ("such as" list, F1–F5) | – | §6, p8 | Done | – |
| F2 | Build | Correlations and accumulators | – | §6, p8 | Done | STF, CFO, LTF and CP correlations, and the detection decision |
| F3 | Build | CFO phase estimation | – | §6, p8 | Done | CORDIC with 16-bit x, y and angle |
| F4 | Build | Phasor generation and CFO compensation using an NCO | – | §6, p8 | Done | – |
| F5 | Build | Other relevant operations you select | – | §6, p8 | – | None selected |
| F6 | Rule | The FFT may stay floating-point | – | §6, p8 | Done | Stays floating-point |
| F7 | Decide | Select word lengths and fractional bits | – | §6, p8 | Done | 12 bits |
| F8 | Decide | Justify them with analysis and experimental results | – | §6, p8–9 | Done | Pass: 14 iterations 83 Hz, 10-bit table 54.7 dB, 24-bit NCO 0.6 Hz; match the analysis |
| F9 | Report | Specify rounding and overflow handling | – | §6, p8 | Done | Round to nearest, saturate |
| F10 | Test | Effects of quantization on intermediate results | – | §6, p8 | Done | At 12 bits every stage has at least 48 dB signal-to-quantization ratio; plotted |
| F11 | Test | Effects of word length on synchronization accuracy and performance | – | §6, p8 | Done | 8 bits or more is close to floating point in detection, timing, CFO and BER; plotted |
| F12 | Test | Compare with floating-point | – | §6, p8 | Done | 697 vs 699 bit errors at 4 dB, 72 vs 72 at 5 dB |
| F13 | Report | Address quantization error, range and overflow, saturation, CFO accuracy, detection and timing, and final BER | 6 topics | §6, p8–9 | Done | All 6 topics in the report's fixed-point section, plus input gain error: 12 bits works from -33 to +3 dB |
| | | **DECISION MATRIX** | | | | |
| M1 | Report | For each decision: problem, alternatives, criteria, their relative importance, selection, justification | 6 fields | §7, p9 | Done | All fields for 9 decisions; every choice is the top scorer. Agree the weights as a group |
| M2 | Report | Decisions "such as" STF window and threshold, CFO, LTF timing, CP timing, equalizer, fixed-point formats | 6 suggested | §7, p9 | Done | All six covered |
| M3 | Report | Show a systematic process, not just a list of final choices | – | §7, p9 | Done | Same four steps for each decision |
| | | **DELIVERABLES** | | | | |
| D1 | Submit | Source code in clearly identified modules | – | §8, p10 | Done | – |
| D2 | Submit | Phase I test code and results | – | §8, p10 | Done | `tReceiver` and `tNoise`, results in report section 4 |
| D3 | Submit | Integrated receiver test code and results | – | §8, p10 | Done | `tSystem`: all 11 cases pass their limits |
| D4 | Submit | Fixed-point source code and evaluation results | – | §8, p10 | Done | `tFixedPoint`, results in report section 6 |
| D5 | Submit | Completed decision matrix | – | §8, p10 | Done | See M1 |
| D6 | Submit | Concise report: architecture, algorithms, test method, results, fixed-point evaluation and decisions, with equations, plots and tables | No length given | §8, p10 | Done | All required parts, both names and IDs; also as `docs/report.pdf` |
| D7 | Discussion | Be ready to demonstrate the receiver and explain your decisions | – | §8, p10 | – | – |
| | | **BONUS: AGC (OPTIONAL)** | | | | |
| X1 | Build | Separate module, before packet detection | – | §10, p11 | Skipped | Optional; we decided not to do it |
| X2 | Decide | Define and justify the power estimation method | – | §10, p11 | Skipped | Optional; we decided not to do it |
| X3 | Decide | Define and justify the gain adjustment method | – | §10, p11 | Skipped | Optional; we decided not to do it |
| X4 | Test | Different input amplitudes | – | §10, p11 | Skipped | Optional; we decided not to do it |
| X5 | Test | Convergence and response to amplitude changes | – | §10, p11 | Skipped | Optional; we decided not to do it |
| X6 | Test | Zero or very low input | – | §10, p11 | Skipped | Optional; we decided not to do it |
| X7 | Test | Integrated without disrupting detection or synchronization | – | §10, p11 | Skipped | Optional; we decided not to do it |
| X8 | Submit | Implementation, independent results and integrated results | – | §10, p11 | Skipped | Optional; we decided not to do it |

## What the brief leaves open

- **Performance limits:** it says "reliably" and "sufficient" without numbers, so we have to choose and justify every pass mark.
- **Modulation and data rate:** it refers to a project configuration but never names one. We chose QPSK rate 1/2.
- **Logistics:** it gives no deadline, submission method or report length.

# Engineering decision matrix
Scores 1 (poor) to 5 (good). Weights sum to 1. Numbers come from `system/run_studies.m` and `run_ber.m`
(MATLAB R2026a; 150 trials per point, 30 packets per BER point, unless stated). Weights and scores are a judgement: the group should agree them.

## 1. STF window L and threshold (perf 0.5, false-alarm margin 0.3, cost 0.2)
Missed % at 0 / 5 dB; no false alarms in 10^6 noise samples for any option.
| Option | Missed | Perf | Margin | Cost | Total |
|---|---|---|---|---|---|
| L=16, th 0.4 | 67 / 0 | 5 | 2 | 5 | 4.1 |
| **L=32, th 0.4** | 87 / 0 | 4 | 4 | 4 | **4.0** |
| L=64, th 0.4 | 96 / 0 | 3 | 5 | 2 | 3.4 |
Noise-only per-sample estimate P(M>th) = (1-th)^(L-1): 5e-4 (L=16), 1e-7 (L=32). L=16 scores slightly higher here;
L=32 is chosen for its much larger false-alarm margin. Be ready to defend this trade.

Threshold with L=32 (MATLAB, `run_phase1_sweeps('detection')`, 1000 packets per SNR, 10^8 noise samples):
| Threshold | Missed at 0 / 2 / 3 / 5 dB | False alarms in 10^8 samples |
|---|---|---|
| 0.2 | 1.9 / 0 / 0 / 0 % | 272 |
| 0.3 | 33 / 0.2 / 0 / 0 % | 1 |
| **0.4** | 87 / 22 / 2.2 / 0 % | 0 |
| 0.5 | 99.5 / 82 / 39 / 0.2 % | 0 |
| 0.6 | 100 / 99 / 94 / 21 % | 0 |
Of these, 0.4 is the lowest threshold with no false alarm seen.

## 2. Coarse CFO window (accuracy 0.6, tolerance of late detection 0.4)
| Products | RMSE at 5 dB | Acc | Tolerance | Total |
|---|---|---|---|---|
| 32 | 15.4 kHz | 2 | 5 | 3.2 |
| **96** | 6.6 kHz | 4 | 4 | **4.0** |
| 128 | 4.7 kHz | 5 | 2 | 3.8 |
All are far inside the fine estimator's 156 kHz range.

## 3. LTF timing (accuracy 0.8, cost 0.2)
| Method | P(exact) 0 / 5 dB | Acc | Cost | Total |
|---|---|---|---|---|
| Single peak | 0.57 / 0.45 | 2 | 5 | 2.6 |
| Normalised single peak | 0.55 / 0.51 | 2 | 3 | 2.2 |
| **Sum at d and d+64** | 1.00 / 1.00 | 5 | 4 | **4.8** |
A single peak cannot tell the two identical symbols apart.

## 4. CP timing averaging (accuracy 0.7, latency 0.3); used as a check only
| Symbols | P(exact) 5 dB | Acc | Latency | Total |
|---|---|---|---|---|
| 1 | 0.57 | 1 | 5 | 2.2 |
| **4** | 0.91 | 3 | 4 | **3.3** |
| 16 | 1.00 | 5 | 1 | 3.8 |
16 symbols scores higher, but short packets may not contain that many, so 4 is used.

## 5. Equalizer (BER 0.6, simplicity 0.4)
Static multipath, 2 dB, 150 packets (MATLAB, `run_phase1_sweeps('equalizer')`).
| Method | BER | BER score | Simplicity | Total |
|---|---|---|---|---|
| **ZF + |H|^2 weighting** | 5.5e-2 | 4 | 5 | **4.4** |
| MMSE | 5.5e-2 | 4 | 3 | 3.6 |
Both give the same bit errors at every SNR from 1 to 5 dB, because weighted soft decisions make the decoder input identical
for QPSK. MMSE also needs a noise estimate, so ZF is chosen for simplicity.

## 6. Pilot phase tracking (BER 0.8, simplicity 0.2)
| Method | BER, AWGN 5 dB | BER score | Simplicity | Total |
|---|---|---|---|---|
| Each symbol alone | 3.8e-3 | 2 | 5 | 2.6 |
| **Linear fit over packet** | no errors (30 packets) | 5 | 3 | **4.6** |
Limit: assumes the common phase is linear in time (constant residual CFO, slow channel).

## 7. Fixed-point word length (BER 0.4, margin 0.3, hardware cost 0.3)
AWGN 4 dB, 30 packets.
| W | BER / packets failed | BER | Margin | Cost | Total |
|---|---|---|---|---|---|
| 4 | 1.8e-2 / 0.73 | 1 | 1 | 5 | 2.2 |
| 8 | 2.5e-3 / 0.20 | 5 | 3 | 4 | 4.1 |
| **12** | 2.2e-3 / 0.23 | 5 | 5 | 3 | **4.4** |
| 16 | 2.2e-3 / 0.23 | 5 | 5 | 1 | 3.8 |
The sweep assumes an ideal AGC. The extra bits of W=12 cover gain error and signal dynamic range.

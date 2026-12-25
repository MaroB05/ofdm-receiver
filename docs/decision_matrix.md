# Engineering decision matrix
Scores 1 (poor) to 5 (good). Weights sum to 1. Numbers come from `system/run_studies.m` and `run_ber.m`
(Octave, 150-200 trials; rerun in MATLAB and update). Weights and scores are a judgement: the group should agree them.

## 1. STF window L and threshold (perf 0.5, false-alarm margin 0.3, cost 0.2)
Missed % at 0 / 5 dB; no false alarms in 10^6 noise samples for any option.
| Option | Missed | Perf | Margin | Cost | Total |
|---|---|---|---|---|---|
| L=16, th 0.4 | 60 / 0 | 5 | 2 | 5 | 4.1 |
| **L=32, th 0.4** | 87 / 0 | 4 | 4 | 4 | **4.0** |
| L=64, th 0.4 | 95 / 0 | 3 | 5 | 2 | 3.4 |
Noise-only per-sample estimate P(M>th) = (1-th)^(L-1): 5e-4 (L=16), 1e-7 (L=32). L=16 scores slightly higher here;
L=32 is chosen for its much larger false-alarm margin. Be ready to defend this trade.

## 2. Coarse CFO window (accuracy 0.6, tolerance of late detection 0.4)
| Products | RMSE at 5 dB | Acc | Tolerance | Total |
|---|---|---|---|---|
| 32 | 14.8 kHz | 2 | 5 | 3.2 |
| **96** | 7.3 kHz | 4 | 4 | **4.0** |
| 128 | 4.6 kHz | 5 | 2 | 3.8 |
All are far inside the fine estimator's 156 kHz range.

## 3. LTF timing (accuracy 0.8, cost 0.2)
| Method | P(exact) 0 / 5 dB | Acc | Cost | Total |
|---|---|---|---|---|
| Single peak | 0.49 / 0.51 | 2 | 5 | 2.6 |
| Normalised single peak | 0.51 / 0.48 | 2 | 3 | 2.2 |
| **Sum at d and d+64** | 1.00 / 1.00 | 5 | 4 | **4.8** |
A single peak cannot tell the two identical symbols apart.

## 4. CP timing averaging (accuracy 0.7, latency 0.3); used as a check only
| Symbols | P(exact) 5 dB | Acc | Latency | Total |
|---|---|---|---|---|
| 1 | 0.52 | 1 | 5 | 2.2 |
| **4** | 0.83 | 3 | 4 | **3.3** |
| 16 | 1.00 | 5 | 1 | 3.8 |
16 symbols scores higher, but short packets may not contain that many, so 4 is used.

## 5. Equalizer (BER 0.6, simplicity 0.4)
Static multipath, 2 dB, 30 packets.
| Method | BER | BER score | Simplicity | Total |
|---|---|---|---|---|
| **ZF + |H|^2 weighting** | 8.6e-2 | 4 | 5 | **4.4** |
| MMSE | 1.1e-1 | 4 | 3 | 3.6 |
The BER gap is within the noise of 30 packets. With weighted soft decisions both give nearly the same decoder input
for QPSK, and MMSE also needs a noise estimate.

## 6. Pilot phase tracking (BER 0.8, simplicity 0.2)
| Method | BER, AWGN 5 dB | BER score | Simplicity | Total |
|---|---|---|---|---|
| Each symbol alone | 1.8e-2 | 2 | 5 | 2.6 |
| **Linear fit over packet** | 2.5e-4 | 5 | 3 | **4.6** |
Limit: assumes the common phase is linear in time (constant residual CFO, slow channel).

## 7. Fixed-point word length (BER 0.4, margin 0.3, hardware cost 0.3)
AWGN 4 dB, 30 packets.
| W | BER / packets failed | BER | Margin | Cost | Total |
|---|---|---|---|---|---|
| 4 | 2.4e-2 / 0.67 | 1 | 1 | 5 | 2.2 |
| 8 | 1.0e-3 / 0.17 | 5 | 3 | 4 | 4.1 |
| **12** | 1.0e-3 / 0.17 | 5 | 5 | 3 | **4.4** |
| 16 | 1.0e-3 / 0.17 | 5 | 5 | 1 | 3.8 |
The sweep assumes an ideal AGC. The extra bits of W=12 cover gain error and signal dynamic range.

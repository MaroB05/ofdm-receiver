# Engineering decision matrix

Every decision follows the same steps:

1. State the **problem**.
2. Set **must-have** limits. An option that misses one is dropped before scoring.
3. **Score** the remaining options from 1 (poor) to 5 (good) on weighted criteria. Weights sum to 1.
4. **Select** the top total and give the reason.

Measurements are from MATLAB R2026a; the script is named in each section. The weights, must-have limits and score bands are our
engineering judgement, not from the brief.

| # | Decision | Selected | Total | Runner-up |
|---|---|---|---|---|
| 1 | STF window and threshold | L = 32, 0.3 | 4.8 | L = 64, 0.3 (4.1) |
| 2 | Coarse CFO window | 96 products | 4.0 | 64 or 128 products (3.8) |
| 3 | LTF timing | Sum at d and d + 64 | 4.8 | None passes the must-have |
| 4 | CP timing: symbols averaged | 4 | 3.3 | 1 or 2 (2.2) |
| 5 | CP timing: use of the result | Earlier only, up to 3 samples | 5.0 | Ignore it (3.8) |
| 6 | Equalizer | ZF | 4.4 | MMSE (3.6) |
| 7 | Pilot phase tracking | Line fit over the packet | 4.6 | Each symbol alone (2.6) |
| 8 | Word length | 12 bits | 4.4 | 8 bits (4.1) |
| 9 | NCO, sine table, CORDIC sizes | 24 bits, 10 bits, 14 iterations | By limits | – |

## 1. STF window L and threshold

**Problem:** find packets at the lowest SNR where they can still be decoded, without triggering on noise.

**Must have:** less than one false alarm per second of noise at 20 MHz (5e-8 per sample, at 95% confidence).

False alarms in 10^8 noise samples and missed packets at 2 / 3 dB (`run_window_study(L)`, 1000 packets per SNR):

| Threshold | L = 16 | L = 32 | L = 64 |
|---|---|---|---|
| 0.2 | 7536, **dropped** | 302, **dropped** | 0; 0 / 0% |
| 0.3 | 155, **dropped** | 0; 0.3 / 0% | 0; 1.0 / 0% |
| 0.4 | 0; 7.2 / 0.7% | 0; 19 / 2.0% | 0; 42 / 6.2% |

Zero events in 10^8 samples means below 3e-8. For L = 32 and 0.3, a second run of 10^8 samples gave one event, so the bound over
both runs is 2.4e-8. Thresholds of 0.5 and 0.6 miss far more packets and were not scored; neither was L = 64 with 0.4.

**Criteria:** short packets failed at 2 dB (0.5), coarse CFO RMSE at 3 dB (0.3), decision delay and memory (0.2). Failures are measured
in the full receiver (`run_window_study('receiver')`, 600 packets), because a missed packet matters only if it could have been decoded.

| Option | Failed at 2 dB | CFO RMSE at 3 dB | Failures | CFO | Cost | Total |
|---|---|---|---|---|---|---|
| L = 16, 0.4 | 67.7% | 11.2 kHz | 3 | 3 | 5 | 3.4 |
| **L = 32, 0.3** | 63.7% | 9.7 kHz | 5 | 5 | 4 | **4.8** |
| L = 32, 0.4 | 72.7% | 11.8 kHz | 2 | 3 | 4 | 2.7 |
| L = 64, 0.2 | 63.3% | 12.1 kHz | 5 | 2 | 2 | 3.5 |
| L = 64, 0.3 | 64.3% | 10.2 kHz | 5 | 4 | 2 | 4.1 |

**Selected: L = 32 with threshold 0.3.** We first used 0.4. This study showed that 0.4 lost packets at 2 to 3 dB for no measurable
benefit, so we changed it. From 4 dB upward all options perform the same.

## 2. Coarse CFO window

**Problem:** estimate the CFO accurately while staying inside the STF, even when detection is late.

**Must have:** worst error well inside the fine estimator's 156 kHz range. All options pass.

**Criteria:** accuracy (0.6), tolerance of late detection (0.4). The segment starts 16 samples after detection, so it leaves the STF
once detection is later than the value below (`run_studies(300)`).

| Products | RMSE at 5 dB | Latest detection | Accuracy | Tolerance | Total |
|---|---|---|---|---|---|
| 32 | 15.6 kHz | 97 samples | 2 | 5 | 3.2 |
| 64 | 8.9 kHz | 65 samples | 3 | 5 | 3.8 |
| **96** | 6.4 kHz | 33 samples | 4 | 4 | **4.0** |
| 128 | 5.0 kHz | 1 sample | 5 | 2 | 3.8 |

**Selected: 96 products**, the most accurate option that still tolerates a late detection.

## 3. LTF timing

**Problem:** the LTF holds two identical symbols, and the receiver must find the first.

**Must have:** exact timing in at least 99% of packets at 5 dB.

**Criteria:** accuracy (0.8), cost (0.2) (`run_studies(300)`).

| Method | Exact at 0 / 5 dB | Accuracy | Cost | Total |
|---|---|---|---|---|
| Single peak | 53 / 55%, **fails must-have** | 2 | 5 | 2.6 |
| Normalized single peak | 57 / 52%, **fails must-have** | 2 | 3 | 2.2 |
| **Sum at d and d + 64** | 100 / 100% | 5 | 4 | **4.8** |

**Selected: the sum.** A single peak cannot tell the two symbols apart; the sum is largest only at the first one.

## 4. CP timing: symbols averaged

**Problem:** averaging more symbols lowers the noise, but short packets have few symbols.

**Must have:** fit in the shortest standard frame, a 14-byte ACK. At 12 Mbit/s that is SIGNAL plus 3 data symbols, 4 in total.

**Criteria:** accuracy (0.7), delay (0.3) (`run_studies(300)`).

| Symbols | Exact at 5 dB | Accuracy | Delay | Total |
|---|---|---|---|---|
| 1 | 58% | 1 | 5 | 2.2 |
| 2 | 53% | 1 | 5 | 2.2 |
| **4** | 87% | 3 | 4 | **3.3** |
| 16 | 100%, **fails must-have** | – | – | – |

**Selected: 4 symbols**, the most an ACK allows. Even shorter packets use the symbols they have. One and two symbols are equal within
the measurement noise.

## 5. CP timing: use of the result

**Problem:** in fading, the LTF peak can follow a late path. CP timing sees all paths, but is noisier. How far should it be trusted?

**Must have:** never move the FFT later, because that can reach the next symbol.

**Criteria:** late FFT windows removed (0.6), risk (0.4). Late windows start past the end of the CP; 500 Model-F packets at 20 dB
(`run_phase1_sweeps('timing')`).

| Rule | Late windows | Benefit | Risk | Total |
|---|---|---|---|---|
| Ignore CP timing | 5.6% | 3 | 5 | 3.8 |
| **Earlier only, up to 3 samples** | 4.0% | 5 | 5 | **5.0** |
| Follow CP timing fully | Can move later, **fails must-have** | – | – | – |

**Selected: earlier only, up to 3 samples.** The gain is small: in 400 packets per point over four fading models, no rule changed the
number of failed packets measurably. The limit of 3 keeps the FFT start at 10 or more samples into the CP, enough for a 10-sample delay.

## 6. Equalizer

**Problem:** undo the channel on each subcarrier before decoding.

**Criteria:** BER (0.6), simplicity (0.4). Static multipath, 2 dB, 150 packets (`run_phase1_sweeps('equalizer')`).

| Method | BER | BER score | Simplicity | Total |
|---|---|---|---|---|
| **ZF, weighted by channel power** | 5.4e-2 | 4 | 5 | **4.4** |
| MMSE | 5.4e-2 | 4 | 3 | 3.6 |

**Selected: ZF.** Both give the same bit errors at every SNR from 1 to 5 dB, because the decoder weights make their inputs identical for
QPSK. MMSE also needs a noise estimate.

## 7. Pilot phase tracking

**Problem:** the CFO left after both stages keeps rotating the symbols during the packet.

**Criteria:** BER (0.8), simplicity (0.2). AWGN 5 dB, 60 packets (`run_studies(300)`).

| Method | BER | BER score | Simplicity | Total |
|---|---|---|---|---|
| Each symbol alone | 3.1e-3 | 2 | 5 | 2.6 |
| **Line fit over the packet** | No errors | 5 | 3 | **4.6** |

**Selected: the line fit**, which averages the pilot noise. It assumes a constant remaining CFO and a slow channel.

## 8. Fixed-point word length W

**Problem:** use the fewest bits that do not harm detection, timing or BER.

**Must have:** no more failed packets than floating point plus 5 points at 4 dB.

**Criteria:** performance (0.4), margin for gain error (0.3), hardware cost (0.3). AWGN 4 dB, 60 packets (`run_studies(300)`).

| W | BER | Packets failed | Performance | Margin | Cost | Total |
|---|---|---|---|---|---|---|
| 4 | 1.6e-2 | 73%, **fails must-have** | 1 | 1 | 5 | 2.2 |
| 8 | 1.2e-3 | 18% | 5 | 3 | 4 | 4.1 |
| **12** | 1.1e-3 | 17% | 5 | 5 | 3 | **4.4** |
| 16 | 1.1e-3 | 17% | 5 | 5 | 1 | 3.8 |
| Floating point | 1.1e-3 | 17% | – | – | – | – |

**Selected: 12 bits.** 8 bits already perform like floating point with an ideal gain. The 4 extra bits extend the tolerance
to a weak input from -18 to -33 dB (`run_fixed_studies('gain')`), which helps because the AGC is not implemented.

## 9. NCO, sine table and CORDIC sizes

**Problem:** size the three CFO blocks so that none limits the receiver.

**Must have:** error far below what channel noise causes. At 20 dB the noise leaves a CFO error of about 600 Hz.

| Block | Limit | Measured (`run_fixed_studies('sizes')`) | Selected |
|---|---|---|---|
| CORDIC iterations | Adds less than 100 Hz to coarse CFO | 10: 430 Hz; 12: 153 Hz; **14: 83 Hz**; 16: 83 Hz | 14; more gives nothing, because the angle word limits it |
| Sine table address | At least 50 dB signal-to-error ratio | 8 bits: 43.0 dB; **10 bits: 54.7 dB**; 12 bits: 63.9 dB | 10; 12 needs four times the memory |
| NCO phase | Less than 1 Hz frequency error | 20 bits: 9.5 Hz; **24 bits: 0.6 Hz**; 28 bits: 0.04 Hz | 24 |

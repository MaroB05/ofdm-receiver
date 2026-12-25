# Synchronized 802.11a OFDM receiver

## Architecture
STF detect -> coarse CFO -> LTF timing -> fine CFO -> derotate -> CP timing check -> FFT -> LS channel estimate
-> pilot phase fit -> ZF -> weighted soft demapping -> Viterbi -> descramble -> CRC. 12 Mbit/s (QPSK, rate 1/2).
Modules are in `code/rx`; settings in `rx_config.m`.

## Key equations
M(d) = |P|^2/(E1 E2), lag 16. CFO: fs/(2 pi 16) arg P (coarse, +/-625 kHz), fs/(2 pi 64) arg P_LTF (fine,
+/-156.25 kHz). H = (Y1+Y2)/(2L). The FFT window starts 3 samples early, the same for LTF and data.

## Testing
Unit tests: `tests/tReceiver.m` (known ground truth). System tests: `run_system_tests(100)`, 100-byte payloads.
| Test | PER | BER | CFO RMSE | Timing error (samples) |
|---|---|---|---|---|
| 1 ideal, 3 timing, 4 CFO, 5 both, 8 multipath | 0 | 0 | <1 Hz | 0 |
| 2 AWGN 8 dB | 0 | 0 | 2.5 kHz | 0 |
| 6 AWGN+timing+CFO 8 dB | 0 | 0 | 2.7 kHz | 0 |
| 7 +/-600 kHz, 10 dB | 0 | 0 | 1.8-2.0 kHz | 0 |
| 7 +620 kHz | 0.10 | 5.1e-2 | wraps | -15..15 |
| 7 +625 kHz | 0.60 | 3.0e-1 | wraps | -24..15 |
Near 625 kHz noise pushes the coarse phase past 180 degrees, giving a 1.25 MHz error that the fine stage cannot
correct. Usable range: about +/-600 kHz.

## BER (AWGN, 100 kHz CFO, 200 packets x 200 bytes per point)
SNR is per time sample. Lost packets (no decodable output) are counted separately from BER.
| SNR dB | Receiver | Perfect sync | Fixed 12-bit | Lost (receiver) |
|---|---|---|---|---|
| 2 | 1.3e-1 | 1.2e-1 | 1.3e-1 | 50/200 |
| 3 | 2.8e-2 | 2.8e-2 | 2.8e-2 | 3/200 |
| 4 | 4.6e-3 | 4.7e-3 | 4.6e-3 | 0 |
| 5 | 1.0e-3 | 9.1e-4 | 1.0e-3 | 0 |
| 6 | 6.6e-5 | 6.6e-5 | 6.6e-5 | 0 |
| 7 | <9.4e-6 | <9.4e-6 | <9.4e-6 | 0 |
(320,000 bits per full point; zero errors reported as the 95% bound 3/N, assuming independent bits.
Viterbi errors come in bursts, so treat the bounds and low-count points as approximate.)
Synchronization costs little from 3 dB upward. At 2 dB packets are lost, mainly a low-SNR detection limit.

## Fixed point
Signed two's complement, round to nearest, saturation (`fx_config.m`), W=12: samples and coefficients Q1.11,
products [16,14], accumulators [20,11], 24-bit NCO with 1024-entry table, 14-iteration CORDIC.
FFT, channel estimate, equalizer, pilot fit and Viterbi remain floating point.
- Range: input scaled to RMS 0.25, so each of I and Q clips at about 5.7 standard deviations; 0 of 340,000 clipped at 4 dB.
- Accumulators: 8 integer bits hold 128 unit-magnitude terms.
- Quantization noise: step 2^-11 gives about 62 dB signal-to-quantization ratio at the input, far above channel SNR.
  At W=5 it is about 20 dB; the sweep shows failure at W=4.
- BER matches floating point to within a few errors (same samples and noise).

## Limitations
Ideal AGC in fixed point; correlator accumulators saturate on the final sum, not at each step; no sample-clock
offset; one packet per buffer; rate fixed; TGn fading (the default channel) not yet evaluated.

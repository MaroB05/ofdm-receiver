# Synchronized OFDM Receiver

A MATLAB receiver for IEEE 802.11a-style packets (QPSK, rate 1/2, 12 Mbit/s), with a transmitter and channel models to test it.
It finds each packet, corrects its timing and carrier frequency offset (CFO), estimates the channel and recovers the data.
The synchronization algorithms are written from scratch, in floating point and in 12-bit fixed point.

Course project for CIE 478, Advanced Wireless Communication Systems, Fall 2026, by Marwan Ragaa and Ahmed Essam.

**Receiver chain:** packet detection → coarse CFO → packet timing → fine CFO → symbol timing → FFT → channel estimation →
equalization and pilot phase correction → Viterbi decoding → CRC check

## Performance

**Bit error rate.** The receiver closely follows a reference with perfect synchronization, and 12-bit fixed point matches floating point.
The gap to the known-channel curve, about 2.4 dB, is the cost of estimating the channel. Hollow markers are upper bounds where no errors occurred.

![Bit error rate against SNR](docs/ber.png)

**Recovering the symbols.** Each column shows the constellation after one more receiver step, for four channel conditions.

![Constellation after each receiver step](docs/constellation_steps.png)

**Packet detection.** With the chosen threshold of 0.3, 0.2% of packets are missed at 2 dB SNR. One false alarm was seen in 2×10⁸ noise samples.

![Missed packets and false alarms](docs/sweep_detection.png)

## Quick start

You need MATLAB (developed in R2026a) with the Communications Toolbox. The TGn fading channels and some tests also need the
WLAN Toolbox. From the `code` folder:

```matlab
setup_paths
run_tests                % all automated tests
run_system_tests(100)    % integrated receiver tests
```

[README_receiver.md](README_receiver.md) lists the commands behind every result.

## Contents

| Path | Contents |
|---|---|
| `code/tx`, `code/channel` | Transmitter and channel models |
| `code/rx` | Receiver, floating and fixed point |
| `code/system`, `code/tests` | Experiments and automated tests |
| [`docs/report.pdf`](docs/report.pdf) | Full report: algorithms, tests, results and design decisions |

**Main limits:** detection is unreliable below 2 dB SNR, the CFO must be within about ±600 kHz, and there is no automatic gain control.

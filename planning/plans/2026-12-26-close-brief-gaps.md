# Plan: close the remaining gaps against the brief

Covers every Partly or Missing item in `BRIEF_CHECKLIST.md` except the AGC bonus (X1-X8), which we are not doing.

| Items | Fix | Evidence |
|---|---|---|
| G6, I1 | Use the CP timing result: if CP timing is earlier than LTF timing, start the FFT earlier by up to 3 samples. Never later, so it cannot add interference. Handle packets shorter than 4 symbols | `tNoise`, `run_phase1_sweeps('timing')` |
| I3 | Test that LTF and CP timing agree within the FFT margin | `tNoise` |
| G5, A3, A4, D2 | Pass/fail noise tests for detection, false alarms, coarse CFO, LTF and CP timing, with the [P] limits in `REQUIREMENTS.md` | `tNoise` |
| D3 | Limits and a pass/fail column in `run_system_tests`; run it as a test | `tSystem` |
| F2 | Quantize the LTF products, the detection comparison and CP timing | `tFixedPoint` |
| F3 | Integer-style CORDIC: fixed word length for x, y and the angle | `tFixedPoint` |
| F8 | Sweep NCO bits, sine table size and CORDIC iterations; compare with analysis | `run_fixed_studies('sizes')` |
| F10 | Signal-to-quantization ratio at each receiver stage against word length | `run_fixed_studies('stages')` |
| F11, F13, D4 | Missed packets, false alarms and timing against word length | `run_fixed_studies('sync')` |
| M1, M3, D5 | Matrix: state the problem and the must-have limits first, drop options that fail them, then score the rest | `run_window_study`, `decision_matrix.md` |

**Order:** receiver changes, tests, planted-bug check, measurements, then the report, matrix and checklist.

**CP rule, measured before choosing it** (400 packets of 200 bytes per point, packets failed at 6 / 10 / 20 dB):

| Channel | Ignore CP | Earlier, up to 3 (chosen) | Follow CP fully |
|---|---|---|---|
| Model-B | 165 / 77 / 4 | 165 / 77 / 4 | 165 / 77 / 4 |
| Model-D | 164 / 33 / 0 | 165 / 33 / 0 | 165 / 32 / 0 |
| Model-E | 140 / 15 / 0 | 140 / 14 / 0 | 137 / 15 / 0 |
| Model-F | 135 / 10 / 0 | 133 / 10 / 0 | 135 / 9 / 0 |

No rule changes the failure rate measurably. The chosen one is kept because it uses the CP result without any risk of moving
the FFT into the next symbol.

## Change made during the work

The STF threshold went from 0.4 to 0.3. The window study showed that 0.4 lost packets at 2 to 3 dB for no measurable benefit, while 0.3
still gives less than one false alarm per second of noise. All affected results were measured again.

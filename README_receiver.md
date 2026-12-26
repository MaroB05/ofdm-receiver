# Receiver: how to run (from code/)
    setup_paths
    run_tests                  % all tests; or one class: tReceiver, tNoise, tFixedPoint, tSystem
    run_system_tests(100)      % brief 5.1
    run_ber(1:7, 1.6e6, 12)    % brief 5.2 and 6, with plot
    run_studies(300)           % data behind docs/decision_matrix.md
    run_phase1_plots(300)      % Phase I figures in docs/
    run_phase1_sweeps          % Phase I accuracy sweeps, plots in docs/
    run_constellations         % constellation figures in docs/
    run_fixed_studies          % fixed-point sizes, quantization, word length and gain error
    run_signal_plots           % detection, timing and channel figures for one packet
    run_window_study(32)       % STF window and threshold (also 16, 64, 'receiver')

The full report is docs/report.pdf, built from docs/report.tex (run pdflatex twice in docs/).

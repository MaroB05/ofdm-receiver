# Receiver: how to run (from code/)
    setup_paths
    run_tests('tReceiver')     % unit tests
    run_system_tests(100)      % brief 5.1
    run_ber(2:7, 1.6e6, 12)    % brief 5.2 and 6, with plot
    run_studies(150)           % data behind docs/decision_matrix.md
    run_phase1_plots(300)      % Phase I figures in docs/
    run_phase1_sweeps          % Phase I accuracy sweeps, plots in docs/
    run_constellations         % constellation figures in docs/

The full report is docs/report.md.

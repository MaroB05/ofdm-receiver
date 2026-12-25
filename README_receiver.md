# Receiver: how to run (from code/)
    setup_paths
    run_tests('tReceiver')     % unit tests
    run_system_tests(100)      % brief 5.1
    run_ber(2:7, 3.2e5, 12)    % brief 5.2 and 6, with plot
    run_studies(150)           % data behind docs/decision_matrix.md

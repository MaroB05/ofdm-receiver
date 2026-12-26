function o = rx_config()
%RX_CONFIG Receiver design choices (justified in docs/decision_matrix.md).
o.fs = 20e6;
o.L = 32;            % STF correlation window
o.threshold = 0.3;   % on M(d)
o.nConsec = 16;      % samples M(d) must stay above threshold (plateau)
o.coarseLen = 96;    % lag-16 products used for coarse CFO
o.backoff = 3;       % FFT window starts this many samples early
o.maxAdvance = 3;    % CP timing may move that window this many samples earlier
o.equalizer = 'zf';  % 'zf' | 'mmse'
o.tracking = 'fit';   % pilot phase: 'fit' | 'symbol'
o.fx = [];           % [] = floating point, or fx_config(W)
o.knownLength = [];  % PSDU length in bytes; [] = read it from SIGNAL
o.genie = [];        % truth from apply_channel: bypass synchronisation (reference)
o.knownChannel = false;  % with genie: also use the true channel (reference)
end

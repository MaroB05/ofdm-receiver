function T = run_system_tests(nPackets)
%RUN_SYSTEM_TESTS The brief's 7 system tests plus a multipath test, with limits.
%   Limits are ours; the brief gives none. Without noise: no failures, CFO error
%   below 1 Hz, exact timing. With noise: at most 1% of packets fail, and the CFO
%   RMSE limit is 3 kHz at 10 dB, scaled to 3.8 kHz at 8 dB. Near +625 kHz some
%   packets must fail: the coarse error (3 kHz RMSE) wraps about 5% of packets at
%   +620 kHz and half of them at +625 kHz.
if nargin < 1, nPackets = 100; end
cfg = default_config();  base = cfg.ch;
base.fading = 'none';  base.snrdB = Inf;  base.padBefore = 0;  base.cfoHz = 0;
%        name                     pad  cfo(Hz)  snr  fading  PER range   CFO rmse  timing
cases = {'1 ideal',                 0,      0,  Inf, 'none', [0 0], 1, 0
         '2 AWGN 8 dB',             0,      0,    8, 'none', [0 0.01], 3.8e3, 0
         '3 timing offset',       537,      0,  Inf, 'none', [0 0], 1, 0
         '4 CFO 200 kHz',           0,  200e3,  Inf, 'none', [0 0], 1, 0
         '5 timing + CFO',        537, -310e3,  Inf, 'none', [0 0], 1, 0
         '6 AWGN+timing+CFO 8dB', 537, -310e3,    8, 'none', [0 0.01], 3.8e3, 0
         '7a CFO +600k 10 dB',    100,  600e3,   10, 'none', [0 0.01], 3e3, 0
         '7b CFO -600k 10 dB',    100, -600e3,   10, 'none', [0 0.01], 3e3, 0
         '7c CFO +620k 10 dB',    100,  620e3,   10, 'none', [0 0.15], Inf, Inf
         '7d CFO +625k 10 dB',    100,  625e3,   10, 'none', [0.3 0.7], Inf, Inf
         '8 multipath, no noise', 100,  100e3,  Inf, 'static', [0 0], 1, 0};
T = struct([]);
fprintf('%-24s %6s %8s %10s %12s %12s  %s\n', 'test','PER','BER','lost','CFO rmse Hz','timing (smp)','result');
for i = 1:size(cases,1)
    ch = base;
    [ch.padBefore, ch.cfoHz, ch.snrdB, ch.fading] = cases{i,2:5};
    err = 0;  bits = 0;  lost = 0;  bad = 0;  c = [];  t = [];
    for k = 1:nPackets
        s = link_trial(ch, rx_config(), 100, k);
        bad = bad + ~s.ok;  lost = lost + s.lost;
        if ~s.lost
            err = err + s.errors;  bits = bits + s.bits;
            c(end+1) = s.cfoError;  t(end+1) = s.timingError; %#ok<AGROW>
        end
    end
    T(i).name = cases{i,1};  T(i).per = bad/nPackets;  T(i).ber = err/max(bits,1);
    T(i).lost = lost;  T(i).cfoRmse = sqrt(mean(c.^2));
    T(i).tMin = min([t NaN]);  T(i).tMax = max([t NaN]);
    range = cases{i,6};
    T(i).pass = T(i).per >= range(1) && T(i).per <= range(2) && ...
        T(i).cfoRmse <= cases{i,7} && max(abs([T(i).tMin T(i).tMax])) <= cases{i,8};
    words = {'FAIL','pass'};
    fprintf('%-24s %6.3f %8.1e %6d/%-3d %12.0f %5d..%-5d  %s\n', T(i).name, T(i).per, ...
        T(i).ber, lost, nPackets, T(i).cfoRmse, T(i).tMin, T(i).tMax, words{T(i).pass+1});
end
end

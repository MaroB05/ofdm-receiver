function T = run_system_tests(nPackets)
%RUN_SYSTEM_TESTS The brief's 7 system tests plus a multipath test.
if nargin < 1, nPackets = 100; end
cfg = default_config();  base = cfg.ch;
base.fading = 'none';  base.snrdB = Inf;  base.padBefore = 0;  base.cfoHz = 0;
%        name                     pad  cfo(Hz)  snr  fading
cases = {'1 ideal',                 0,      0,  Inf, 'none'
         '2 AWGN 8 dB',             0,      0,    8, 'none'
         '3 timing offset',       537,      0,  Inf, 'none'
         '4 CFO 200 kHz',           0,  200e3,  Inf, 'none'
         '5 timing + CFO',        537, -310e3,  Inf, 'none'
         '6 AWGN+timing+CFO 8dB', 537, -310e3,    8, 'none'
         '7a CFO +600k 10 dB',    100,  600e3,   10, 'none'
         '7b CFO -600k 10 dB',    100, -600e3,   10, 'none'
         '7c CFO +620k 10 dB',    100,  620e3,   10, 'none'
         '7d CFO +625k 10 dB',    100,  625e3,   10, 'none'
         '8 multipath, no noise', 100,  100e3,  Inf, 'static'};
T = struct([]);
fprintf('%-24s %6s %8s %10s %12s %12s\n', 'test','PER','BER','lost','CFO rmse Hz','timing (smp)');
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
    fprintf('%-24s %6.3f %8.1e %6d/%-3d %12.0f %5d..%d\n', T(i).name, T(i).per, ...
        T(i).ber, lost, nPackets, T(i).cfoRmse, T(i).tMin, T(i).tMax);
end
end

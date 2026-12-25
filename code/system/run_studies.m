function run_studies(nTrials)
%RUN_STUDIES Measurements behind the decision matrix and fixed-point section.
if nargin < 1, nTrials = 200; end
rng(5);
o = rx_config();
[x, ~] = tx_packet(uint8(1:100).', [1 0 1 1 1 0 1]);
p = mean(abs(x).^2);
awg = @(v, snr) v + sqrt(p/10^(snr/10)/2)*(randn(size(v)) + 1j*randn(size(v)));
pad = [zeros(100,1); x; zeros(100,1)];

fprintf('== STF: missed %% at 0 / 5 dB, false alarms per 1e6 noise samples\n');
for L = [16 32 64]
    for th = [0.4 0.5 0.6]
        q = o;  q.L = L;  q.threshold = th;  miss = [0 0];  snr = [0 5];
        for i = 1:2
            for t = 1:nTrials
                [f, d] = stf_detect(awg(pad,snr(i)), q);
                miss(i) = miss(i) + ~(f && d > 101-L && d < 101+160);
            end
        end
        fa = 0;
        for t = 1:10, fa = fa + stf_detect(randn(1e5,1)+1j*randn(1e5,1), q); end
        fprintf('L=%2d th=%.1f  miss %5.1f %5.1f   FA blocks %d/10\n', L, th, 100*miss/nTrials, fa);
    end
end

fprintf('== Coarse CFO RMSE (Hz) at 5 dB vs window\n');
for n = [32 64 96 128]
    e = zeros(nTrials,1);
    for t = 1:nTrials, y = awg(x(1:n+16),5);  e(t) = coarse_cfo(y, o); end
    fprintf('%4d products: %6.0f\n', n, sqrt(mean(e.^2)));
end

fprintf('== LTF timing, P(exact) at 0 / 5 dB\n');
[~, ref] = build_preamble();
for t = 1:2
    snr = [0 5];  ok = [0 0 0];
    for i = 1:nTrials
        y = awg(pad, snr(t));
        d = ltf_timing(y, 201, 401, o);                 % true start is 293
        c = filter(conj(flipud(ref.ltfTime)), 1, y(201:401+63));  c = abs(c(64:end));
        [~, k] = max(c);
        en = filter(ones(64,1),1,abs(y(201:464)).^2);
        cn = c ./ sqrt(en(64:end));
        [~, kn] = max(cn);
        ok = ok + [d==293, k+200==293, kn+200==293];
    end
    fprintf('%d dB: two-symbol sum %.2f, single peak %.2f, normalised single %.2f\n', snr(t), ok/nTrials);
end

fprintf('== CP timing P(exact) at 5 dB vs symbols averaged\n');
for n = [1 4 16]
    ok = 0;
    for t = 1:nTrials, ok = ok + (cp_timing(awg(pad,5), 421, n, 8) == 0); end
    fprintf('%2d symbols: %.2f\n', n, ok/nTrials);
end

cfg = default_config();  ch = cfg.ch;  ch.snrdB = 8;  ch.cfoHz = 100e3;
n = max(20, round(nTrials/5));
fprintf('== Equalizer and FFT backoff, static multipath 2 dB (BER)\n');
ch.fading = 'static';  ch.snrdB = 2;
for c = {'zf',3; 'mmse',3; 'zf',0; 'zf',8}.'
    q = o;  q.equalizer = c{1};  q.backoff = c{2};
    fprintf('%-5s backoff %d: %.2e\n', c{1}, c{2}, study_ber(ch, q, n));
end

fprintf('== Pilot tracking, AWGN 5 dB (BER)\n');
ch.fading = 'none';  ch.snrdB = 5;
for c = {'fit','symbol'}
    q = o;  q.tracking = c{1};
    fprintf('%-6s: %.2e\n', c{1}, study_ber(ch, q, n));
end

fprintf('== Word length (AWGN 4 dB): BER, packets failed, CFO rmse Hz\n');
ch.fading = 'none';  ch.snrdB = 4;
for W = [4 5 6 8 10 12 16 0]
    q = o;  if W, q.fx = fx_config(W); end
    [b, per, c] = study_ber(ch, q, n);
    fprintf('W=%2d: %.2e  %.2f  %.0f\n', W, b, per, c);
end
end

function [ber, per, cfo] = study_ber(ch, o, n)
e = 0;  b = 0;  bad = 0;  c = [];
for k = 1:n
    s = link_trial(ch, o, 200, k);
    bad = bad + ~s.ok;
    if ~s.lost, e = e + s.errors;  b = b + s.bits;  c(end+1) = s.cfoError; end %#ok<AGROW>
end
ber = e/max(b,1);  per = bad/n;  cfo = sqrt(mean(c.^2));
end

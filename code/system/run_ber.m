function R = run_ber(snrs, maxBits, W)
%RUN_BER BER vs SNR: full receiver, perfect-sync reference, and (if W is
%   given) the fixed-point receiver on the same input samples and noise.
if nargin < 1, snrs = 2:8; end
if nargin < 2, maxBits = 1e6; end
if nargin < 3, W = 12; end
cfg = default_config();  ch = cfg.ch;
ch.fading = 'none';  ch.cfoHz = 100e3;
names = {'receiver','perfect sync', sprintf('fixed %d-bit', W)};
o = {rx_config(), rx_config(), rx_config()};
o{2}.genie = true;  o{3}.fx = fx_config(W);
R = struct('snr', snrs);
R.bits = zeros(3,numel(snrs));  R.errors = R.bits;  R.lost = R.bits;
for m = 1:3
    for i = 1:numel(snrs)
        ch.snrdB = snrs(i);  k = 0;
        while k*1600 < maxBits && (R.errors(m,i) < 100 || k < 200)
            k = k + 1;
            s = link_trial(ch, o{m}, 200, k);
            R.lost(m,i) = R.lost(m,i) + s.lost;
            if ~s.lost
                R.errors(m,i) = R.errors(m,i) + s.errors;
                R.bits(m,i) = R.bits(m,i) + s.bits;
            end
        end
    end
end
R.ber = R.errors ./ max(R.bits,1);
zero = R.errors == 0;
R.ber(zero) = 3 ./ max(R.bits(zero),1);      % 95% upper bound, not zero
for m = 1:3
    fprintf('--- %s ---\n SNR     bits  errors  lost   BER\n', names{m});
    for i = 1:numel(snrs)
        mark = ' ';  if R.errors(m,i) == 0, mark = '<'; end
        fprintf('%4g %8d %7d %5d  %c%.1e\n', snrs(i), R.bits(m,i), R.errors(m,i), ...
            R.lost(m,i), mark, R.ber(m,i));
    end
end
figure;  semilogy(snrs, R.ber.', 'o-');  grid on;  legend(names);
xlabel('SNR per sample (dB)');  ylabel('BER after Viterbi');
title('12 Mbit/s, AWGN, CFO 100 kHz (hollow bound where no errors)');
end

function run_fixed_studies(part, trials)
%RUN_FIXED_STUDIES Fixed-point measurements; figures are saved in docs/.
%   'stages': signal-to-quantization ratio at each receiver stage vs word length
%   'sizes':  NCO bits, sine table size and CORDIC iterations, against analysis
%   'sync':   detection, false alarms, timing and CFO accuracy vs word length
%   'gain':   packet failures when the input gain is wrong, 8 and 12 bits (trials
%             packets per point, 60 by default)
%   Fixed and floating point always see the same packets and noise.
if nargin < 1
    for q = {'stages','sizes','sync','gain'}, run_fixed_studies(q{1}); end
    return
end
s = RandStream('mt19937ar','Seed',50);  f = rx_config();
[x, ~] = tx_packet(uint8((1:100).'), [1 0 1 1 1 0 1]);  p = mean(abs(x).^2);
pad = [zeros(100,1); x; zeros(100,1)];  n = (0:numel(pad)-1).';
noisy = @(y, snr) y + sqrt(p/10^(snr/10)/2)*(randn(s,size(y)) + 1j*randn(s,size(y)));
c = [37 125 224; 244 114 48; 0 184 148; 120 94 200]/255;
W = [4 5 6 8 10 12 14 16];
docs = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))),'docs');
switch part
    case 'stages'
        names = {'Input samples','STF correlation','CFO-corrected samples','LTF correlation','Channel estimate','Equalized symbols'};
        S = zeros(6,numel(W));  E = S;  df = 100e3;  trials = 50;
        for k = 1:trials
            r = noisy(pad.*exp(2j*pi*df*n/20e6), 20);
            for i = 1:numel(W)
                o = f;  o.fx = fx_config(W(i));
                a = r * o.fx.agcRms / sqrt(mean(abs(r).^2));  b = fx_input(r, o);
                A = stages(a, df, f, f);  B = stages(b, df, o, f);
                for j = 1:6
                    S(j,i) = S(j,i) + sum(abs(A{j}(:)).^2);  E(j,i) = E(j,i) + sum(abs(A{j}(:)-B{j}(:)).^2);
                end
            end
        end
        D = 10*log10(S./E);
        fprintf('Signal-to-quantization ratio (dB), W =%s\n', sprintf(' %5d', W));
        for j = 1:6, fprintf('%-24s%s\n', names{j}, sprintf(' %5.1f', D(j,:))); end
        fig = figure('Visible','off','Color','w','Position',[0 0 760 480]);  theme(fig,'light');
        col = [c; 0.35 0.35 0.35; 0.85 0.6 0];  mark = 'os^dv>';  hold on;  grid on;
        for j = 1:6, plot(W, D(j,:), ['-' mark(j)], 'Color',col(j,:), 'LineWidth',2, 'MarkerFaceColor',col(j,:)); end
        xline(12, '--', 'Ours', 'HandleVisibility','off');  yline(20, ':', 'Channel noise at 20 dB SNR', 'HandleVisibility','off');
        xticks(W);  xlabel('Word length W (bits)');  ylabel('Signal-to-quantization ratio (dB)');
        title('Quantization noise at each receiver stage');  legend(names, 'Location','southoutside','NumColumns',3);
        exportgraphics(fig, fullfile(docs,'fixed_stages.png'), 'Resolution',150);  close(fig);
    case 'sizes'
        base = f;  base.fx = fx_config(12);  z = exp(2j*pi*rand(s,3000,1));
        fprintf('CORDIC iterations: worst angle error, as coarse / fine CFO error\n');
        for it = [4 6 8 10 12 14 16]
            fx = base.fx;  fx.cordic = it;  e = zeros(size(z));
            for k = 1:numel(z), e(k) = angle(exp(1j*(fx_angle(z(k), fx) - angle(z(k))))); end
            m = max(abs(e));
            fprintf('  %2d: %.1e rad (analysis: last step %.1e, LSB %.1e)  %7.0f / %6.0f Hz\n', it, m, atan(2^-(it-1)), 2^-fx.ang(2), m*20e6/(2*pi*16), m*20e6/(2*pi*64));
        end
        fprintf('Sine table address bits: SNR after compensation (analysis: 6.02 b - 5.2 dB, 12-bit samples limit it)\n');
        r = 0.5*exp(2j*pi*rand(s,4000,1));                  % about a 400-byte packet
        for b = [4 6 8 10 12 14]
            o = base;  o.fx.lut = b;  q = zeros(1,200);
            for k = 1:200
                df = (2*rand(s)-1)*600e3;  u = compensate_cfo(r, df, f);  v = compensate_cfo(r, df, o);
                v = v*exp(-1j*angle(u'*v));  q(k) = sum(abs(v-u).^2)/sum(abs(u).^2);
            end
            fprintf('  %2d: %5.1f dB (analysis %5.1f)\n', b, -10*log10(mean(q)), 6.02*b - 5.2);
        end
        fprintf('NCO phase bits: largest frequency error, and phase drift over a 4095-byte packet\n');
        len = 400 + 80*ceil((16+8*4095+6)/48);
        for b = [12 16 20 24 28]
            e = 20e6/2^(b+1);  fprintf('  %2d: %9.2f Hz  %8.2f degrees over %d samples\n', b, e, 360*e*len/20e6, len);
        end
    case 'sync'
        W = [4 5 6 8 10 12 16 0];  trials = 500;  snr = 0:3;
        miss = zeros(numel(W),4);  ltf = zeros(numel(W),1);  cp = ltf;  ec = zeros(numel(W),trials);  ef = ec;  fa = ltf;
        head = pad(1:900);  m = n(1:900);
        for k = 1:trials
            df = (2*rand(s)-1)*500e3;  turned = head.*exp(2j*pi*df*m/20e6);
            det = arrayfun(@(q) {noisy(turned, q)}, snr);
            low = noisy(head, 0);  mid = noisy(head, 4);  ten = noisy(turned, 10);
            for i = 1:numel(W)
                o = f;  if W(i), o.fx = fx_config(W(i)); end
                for j = 1:4
                    [ok, d] = stf_detect(fx_input(det{j}, o), o);
                    miss(i,j) = miss(i,j) + ~(ok && d > 101-48 && d <= 101+112);
                end
                ltf(i) = ltf(i) + isequal(ltf_timing(fx_input(low, o), 201, 401, o), 293);
                cp(i) = cp(i) + (abs(cp_timing(fx_input(mid, o), 421, 4, 8, o)) <= 1);
                y = fx_input(ten, o);  g = coarse_cfo(y(117:228), o);
                ec(i,k) = g - df;  ef(i,k) = g + fine_cfo(compensate_cfo(y, g, o), 293, o) - df;
            end
        end
        blocks = 20;
        for b = 1:blocks
            v = randn(s,5e5,1) + 1j*randn(s,5e5,1);
            for i = 1:numel(W)
                o = f;  if W(i), o.fx = fx_config(W(i)); end
                fa(i) = fa(i) + stf_detect(fx_input(v, o), o);
            end
        end
        fprintf('  W  missed %% at 0/1/2/3 dB      false alarms  LTF exact 0 dB  CP within 1, 4 dB  coarse/fine RMSE 10 dB\n');
        for i = 1:numel(W)
            fprintf('%3d  %5.1f %5.1f %5.1f %5.1f   %d of %d blocks   %5.1f%%   %5.1f%%   %5.0f / %5.0f Hz\n', W(i), 100*miss(i,:)/trials, ...
                fa(i), blocks, 100*ltf(i)/trials, 100*cp(i)/trials, rms(ec(i,:)), rms(ef(i,:)));
        end
        fig = figure('Visible','off','Color','w','Position',[0 0 1100 430]);  theme(fig,'light');
        tiledlayout(fig,1,2,'TileSpacing','compact','Padding','compact');  v = 1:numel(W);
        lab = [compose('%d', W(1:end-1)) {'float'}];
        nexttile;  hold on;  grid on;  mark = 'os^';
        for j = 1:3, plot(v, 100*miss(:,j)/trials, ['-' mark(j)], 'Color',c(j,:), 'LineWidth',2, 'MarkerFaceColor',c(j,:)); end
        xticks(v);  xticklabels(lab);  ylim([0 100]);  xlabel('Word length W (bits)');  ylabel('Missed packets (%)');  title('Detection');
        legend({'0 dB','1 dB','2 dB'}, 'Location','southoutside','Orientation','horizontal');
        nexttile;  hold on;  grid on;
        plot(v, 100*ltf/trials, '-o', 'Color',c(1,:), 'LineWidth',2, 'MarkerFaceColor',c(1,:));
        plot(v, 100*cp/trials, '-s', 'Color',c(2,:), 'LineWidth',2, 'MarkerFaceColor',c(2,:));
        xticks(v);  xticklabels(lab);  ylim([0 105]);  xlabel('Word length W (bits)');  ylabel('Packets (%)');  title('Timing');
        legend({'LTF exact, 0 dB','CP within 1 sample, 4 dB'}, 'Location','southoutside','Orientation','horizontal');
        exportgraphics(fig, fullfile(docs,'fixed_sync.png'), 'Resolution',150);  close(fig);
    case 'gain'
        if nargin < 2, trials = 60; end
        W = [8 12];  G = -42:3:12;  snr = 6;
        ch = default_config().ch;  ch.fading = 'none';  ch.cfoHz = 100e3;  ch.snrdB = snr;
        fail = zeros(numel(W),numel(G));  clip = zeros(1,numel(G));  ref = 0;  total = 0;
        for k = 1:trials
            a = link_trial(ch, f, 200, k);  ref = ref + ~a.ok;
            for i = 1:numel(W)
                for j = 1:numel(G)
                    o = f;  o.fx = fx_config(W(i));  o.fx.agcRms = o.fx.agcRms*10^(G(j)/20);
                    a = link_trial(ch, o, 200, k);  fail(i,j) = fail(i,j) + ~a.ok;
                end
            end
        end
        [x, ~] = tx_packet(uint8(randi(s,[0 255],200,1)), [1 0 1 1 1 0 1]);
        for k = 1:20                                    % share of I and Q values beyond full scale
            r = apply_channel(x, ch, k);  v = [real(r); imag(r)]*0.25/sqrt(mean(abs(r).^2));  total = total + numel(v);
            for j = 1:numel(G), clip(j) = clip(j) + sum(abs(v)*10^(G(j)/20) >= 1); end
        end
        fprintf('Failed packets of %d at %g dB SNR (floating point: %d)\n  gain dB  %s   clipped %%\n', trials, snr, ref, sprintf('  W=%-3d', W));
        for j = 1:numel(G), fprintf('  %+7d  %s   %8.3f\n', G(j), sprintf('%7d', fail(:,j)), 100*clip(j)/total); end
        fig = figure('Visible','off','Color','w','Position',[0 0 760 460]);  theme(fig,'light');  hold on;  grid on;
        plot(G, 100*fail(1,:)/trials, '-s', 'Color',c(2,:), 'LineWidth',2, 'MarkerFaceColor',c(2,:));
        plot(G, 100*fail(2,:)/trials, '-o', 'Color',c(1,:), 'LineWidth',2, 'MarkerFaceColor',c(1,:));
        yline(100*ref/trials, '--', 'HandleVisibility','off');  xline(0, ':', 'HandleVisibility','off');
        xticks(-42:6:12);  xlim([G(1) G(end)]);  ylim([0 100]);
        xlabel('Input gain error (dB)');  ylabel('Failed packets (%)');  title(sprintf('Effect of input gain error, %g dB SNR', snr));
        legend({'8 bits','12 bits'}, 'Location','southoutside','Orientation','horizontal');
        exportgraphics(fig, fullfile(docs,'fixed_gain.png'), 'Resolution',150);  close(fig);
    otherwise
        error('ofdm:fixed:part', 'Unknown part "%s".', part);
end
end

function q = stages(r, df, o, f)
% Packet starts at sample 101. The same CFO is removed in both cases, so only
% quantization differs. The equalizer is floating point (f) by design.
[~, ~, ~, P] = stf_detect(r, o);
y = compensate_cfo(r, df, o);
[~, metric] = ltf_timing(y, 281, 305, o);
H = channel_estimate(y, 290);  X = zeros(48,8);
for k = 1:8
    X(:,k) = equalize_symbol(fft(y(290 + 208 + 80*(k-1) + 16 + (0:63))), H, 0, 0, f.equalizer);
end
H = H(H ~= 0);
q = {r, P(101:212), y, metric, H, X};
end

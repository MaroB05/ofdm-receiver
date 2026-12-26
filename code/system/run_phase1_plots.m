function run_phase1_plots(nTrials)
%RUN_PHASE1_PLOTS Phase I figures for the report, saved in docs/.
%   phase1_timing.png:  CP metric and valid FFT window positions (brief 4.5)
%   phase1_channel.png: channel estimate error and EVM vs SNR, constellation (4.6)
if nargin < 1, nTrials = 300; end
s = RandStream('mt19937ar','Seed',10);
docs = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))),'docs');
[x, tx] = tx_packet(uint8((1:100).'), [1 0 1 1 1 0 1]);
p = mean(abs(x).^2);
noisy = @(y, snr) y + sqrt(p/10^(snr/10)/2)*(randn(s,size(y)) + 1j*randn(s,size(y)));
c = [37 125 224; 244 114 48; 0 184 148]/255;        % blue, orange, aqua

f = figure('Visible','off','Color','w','Position',[0 0 1100 420]);
theme(f,'light');                                   % MATLAB otherwise follows the desktop theme
tiledlayout(f,1,2,'TileSpacing','compact','Padding','compact');
nexttile;  hold on;  grid on;
[~, clean] = cp_timing(x, 481, 1, 100);  [~, n10] = cp_timing(noisy(x,10), 481, 1, 100);
plot(-100:100, n10, 'Color',c(2,:), 'LineWidth',1.5);
plot(-100:100, clean, 'Color',c(1,:), 'LineWidth',2);
xlabel('Offset from a symbol boundary (samples)');  ylabel('CP metric (one symbol)');
title('CP timing metric peaks every 80 samples');
legend({'10 dB','No noise'}, 'Location','southoutside','Orientation','horizontal');
nexttile;  hold on;  grid on;
D = [3 7 12];  mark = 'os^';
for i = 1:3
    h = zeros(D(i)+1,1);  h(1) = 1;  h(end) = 0.5;
    e = fft_window_error(filter(h,1,x), tx.symbols, 0:20);
    plot(0:20, e, ['-' mark(i)], 'Color',c(i,:), 'LineWidth',2, 'MarkerFaceColor',c(i,:));
    ok = find(e < 1e-10) - 1;
    fprintf('Delay %2d samples: valid FFT starts %d to %d (%d positions)\n', D(i), ok(1), ok(end), numel(ok));
end
set(gca,'YScale','log','YLim',[1e-16 10]);
xline(16 - rx_config().backoff, '--', 'Our receiver', 'LabelVerticalAlignment','middle', 'HandleVisibility','off');
xlabel('FFT start after the CP begins (samples)');  ylabel('Largest symbol error, no noise');
title('Valid FFT positions shrink as delay grows');
legend(compose('Delay %d samples', D), 'Location','southoutside','Orientation','horizontal');
exportgraphics(f, fullfile(docs,'phase1_timing.png'), 'Resolution',150);

snr = 0:5:25;  one = zeros(size(snr));  two = one;  evm = one;
h = [1; 0; 0.4j; 0; 0.2];  y = filter(h,1,x);  want = fft(h,64);
[~, ref] = build_preamble();  a = ref.ltfFreq ~= 0;
for i = 1:numel(snr)
    for k = 1:nTrials
        z = noisy(y, snr(i));  H = channel_estimate(z, 193);  Y = fft(z(193:256));
        two(i) = two(i) + mean(abs(H(a) - want(a)).^2)/nTrials;
        one(i) = one(i) + mean(abs(Y(a)./ref.ltfFreq(a) - want(a)).^2)/nTrials;
    end
end
used = snr >= 5;                                    % detection is unreliable below 5 dB
pad = [zeros(100,1); x; zeros(100,1)];  pad = pad .* exp(2j*pi*100e3*(0:numel(pad)-1).'/20e6);
evm(~used) = NaN;
for i = find(used)
    m = 0;
    for k = 1:nTrials
        [~, ~, info] = ofdm_receive(noisy(pad, snr(i)));
        if isempty(info.data) || isempty(info.data.symbols), continue; end
        m = m + 1;  evm(i) = evm(i) + mean(abs(info.data.symbols(:) - tx.symbols(:)).^2);
        if snr(i) == 15, last = info.data.symbols; end
    end
    evm(i) = 100*sqrt(evm(i)/m);
end
fprintf('SNR %2d dB: channel MSE one symbol %.4f, average %.4f, EVM %.1f%%\n', [snr; one; two; evm]);

f = figure('Visible','off','Color','w','Position',[0 0 1300 430]);
theme(f,'light');
tiledlayout(f,1,3,'TileSpacing','compact','Padding','compact');
nexttile;  semilogy(snr, one, '-s', snr, two, '-o', 'LineWidth',2);  grid on;
set(gca,'ColorOrder',c([2 1],:));
xlabel('SNR per sample (dB)');  ylabel('Mean squared error');  title('Channel estimate error');
legend({'One LTF symbol','Average of two'}, 'Location','southoutside','Orientation','horizontal');
nexttile;  plot(snr(used), evm(used), '-o', 'Color',c(1,:), 'LineWidth',2, 'MarkerFaceColor',c(1,:));  grid on;
xlabel('SNR per sample (dB)');  ylabel('EVM (%)');  ylim([0 80]);  title('Equalized vs transmitted symbols');
nexttile;  hold on;  grid on;
scatter(real(last(:)), imag(last(:)), 10, c(1,:), 'filled', 'MarkerFaceAlpha',0.4);
plot([1 1 -1 -1]/sqrt(2), [1 -1 1 -1]/sqrt(2), '+', 'Color',c(2,:), 'MarkerSize',13, 'LineWidth',2);
axis equal;  axis([-1.8 1.8 -1.8 1.8]);  xlabel('In-phase');  ylabel('Quadrature');  title('One packet at 15 dB');
legend({'Equalized','Transmitted'}, 'Location','southoutside','Orientation','horizontal');
exportgraphics(f, fullfile(docs,'phase1_channel.png'), 'Resolution',150);
end

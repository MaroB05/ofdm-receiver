function run_signal_plots()
%RUN_SIGNAL_PLOTS One example packet for the report, saved in docs/.
%   sync_signals.png:     detection metric and LTF timing metric
%   channel_response.png: estimated and true channel in static multipath
docs = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))),'docs');
c = [37 125 224; 244 114 48]/255;                   % blue, orange
o = rx_config();
[x, ~] = tx_packet(uint8((1:100).'), [1 0 1 1 1 0 1]);
ch = default_config().ch;  ch.fading = 'none';  ch.cfoHz = 100e3;  ch.snrdB = 10;
[r, truth] = apply_channel(x, ch, 1);  s0 = truth.packetStart;
[found, d, M] = stf_detect(r, o);  assert(found);
r1 = compensate_cfo(r, coarse_cfo(r(d+16:d+127), o), o);   % 96 products, as in the receiver
from = d + 60;  [t, m] = ltf_timing(r1, from, d + 260, o);

f = figure('Visible','off','Color','w','Position',[0 0 1100 420]);  theme(f,'light');
tiledlayout(f,1,2,'TileSpacing','compact','Padding','compact');
nexttile;  hold on;  grid on;
plot((1:numel(M)) - s0, M, 'Color',c(1,:), 'LineWidth',1.5);
yline(o.threshold, '--', 'Threshold 0.3', 'LabelHorizontalAlignment','right');
plot(d - s0, M(d), 'o', 'Color',c(2,:), 'MarkerFaceColor',c(2,:), 'MarkerSize',9);
xlim([-100 400]);  ylim([0 1]);  title('STF detection metric');
xlabel('Samples after the packet starts');  ylabel('M(d)');
legend({'Metric','','Detected here'}, 'Location','southoutside','Orientation','horizontal');
nexttile;  hold on;  grid on;
plot(from + (0:numel(m)-1) - s0, m/max(m), 'Color',c(1,:), 'LineWidth',1.5);
plot(t - s0, 1, 'o', 'Color',c(2,:), 'MarkerFaceColor',c(2,:), 'MarkerSize',9);
ylim([0 1.08]);  title('LTF timing metric');
xlabel('Samples after the packet starts');  ylabel('Normalized metric');
legend({'Sum at d and d + 64','First long symbol'}, 'Location','southoutside','Orientation','horizontal');
exportgraphics(f, fullfile(docs,'sync_signals.png'), 'Resolution',150);
fprintf('Detected %d, long symbol %d samples after the packet start (true 192)\n', d-s0, t-s0);

ch.fading = 'static';  ch.cfoHz = 0;  ch.snrdB = 20;
[r, truth] = apply_channel(x, ch, 1);
H = channel_estimate(r, truth.packetStart + 192);
h = zeros(64,1);  h(ch.static.delays + 1) = ch.static.gains;  G = fft(h);
k = [-26:-1 1:26];  i = mod(k,64) + 1;
f = figure('Visible','off','Color','w','Position',[0 0 1100 420]);  theme(f,'light');
tiledlayout(f,1,2,'TileSpacing','compact','Padding','compact');
nexttile;  hold on;  grid on;
plot(k, abs(G(i)), 'Color',c(1,:), 'LineWidth',2);
plot(k, abs(H(i)), 'o', 'Color',c(2,:), 'MarkerFaceColor',c(2,:), 'MarkerSize',5);
xlim([-27 27]);  ylim([0 2]);  title('Magnitude');  xlabel('Subcarrier');  ylabel('|H|');
legend({'True','Estimated'}, 'Location','southoutside','Orientation','horizontal');
nexttile;  hold on;  grid on;
plot(k, angle(G(i))*180/pi, 'Color',c(1,:), 'LineWidth',2);
plot(k, angle(H(i))*180/pi, 'o', 'Color',c(2,:), 'MarkerFaceColor',c(2,:), 'MarkerSize',5);
xlim([-27 27]);  title('Phase');  xlabel('Subcarrier');  ylabel('Phase (degrees)');
legend({'True','Estimated'}, 'Location','southoutside','Orientation','horizontal');
exportgraphics(f, fullfile(docs,'channel_response.png'), 'Resolution',150);
fprintf('Channel error at 20 dB: MSE %.4f\n', mean(abs(H(i)-G(i)).^2));
end

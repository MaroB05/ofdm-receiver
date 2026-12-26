function plot_ber(R, W)
%PLOT_BER Draw the result of run_ber and save it as docs/ber.png.
%   Points with no errors are drawn hollow at their 95% upper bound.
c = [37 125 224; 244 114 48; 0 184 148; 90 90 90]/255;   % blue, orange, aqua, gray
order = [2 1 3 4];  mark = 'so^d';  width = [6 3 1.5 1.5];  size_ = [13 9 5 7];
names = {'Perfect sync','Receiver (floating point)', sprintf('Receiver (fixed point, %d bits)', W), 'Known channel and sync'};
f = figure('Visible','off','Color','w','Position',[0 0 720 480]);  theme(f,'light');
for j = 1:4
    m = order(j);  col = c(j,:);
    semilogy(R.snr, R.ber(m,:), '-', 'Color',col, 'LineWidth',width(j), 'HandleVisibility','off');  hold on;
    z = R.errors(m,:) == 0;
    semilogy(R.snr(~z), R.ber(m,~z), mark(j), 'Color',col, 'MarkerFaceColor',col, 'MarkerSize',size_(j), 'DisplayName',names{j});
    semilogy(R.snr(z), R.ber(m,z), mark(j), 'Color',col, 'MarkerFaceColor','w', 'MarkerSize',size_(j), 'LineWidth',1.5, 'HandleVisibility','off');
end
grid on;  xticks(R.snr);  xlabel('SNR per sample (dB)');  ylabel('BER after Viterbi');
title('BER, 12 Mbit/s, AWGN, 100 kHz CFO');
legend('Location','southoutside','NumColumns',2);
exportgraphics(f, fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))),'docs','ber.png'), 'Resolution',150);
close(f);
end

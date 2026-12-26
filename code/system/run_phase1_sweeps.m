function run_phase1_sweeps(part)
%RUN_PHASE1_SWEEPS Phase I accuracy sweeps; figures are saved in docs/.
%   part: 'detection' | 'cfo' | 'timing' | 'equalizer'. No argument runs all.
if nargin < 1
    for q = {'detection','cfo','timing','equalizer'}, run_phase1_sweeps(q{1}); end
    return
end
s = RandStream('mt19937ar','Seed',20);  o = rx_config();
[x, ~] = tx_packet(uint8((1:100).'), [1 0 1 1 1 0 1]);  p = mean(abs(x).^2);
noisy = @(y, snr) y + sqrt(p/10^(snr/10)/2)*(randn(s,size(y)) + 1j*randn(s,size(y)));
shift = @(y, f) y .* exp(2j*pi*f*(0:numel(y)-1).'/20e6);
c = [37 125 224; 244 114 48; 0 184 148]/255;        % blue, orange, aqua
f = figure('Visible','off','Color','w','Position',[0 0 1100 430]);  theme(f,'light');
tl = tiledlayout(f,1,2,'TileSpacing','compact','Padding','compact');
switch part
    case 'detection'
        th = [0.2 0.3 0.4 0.5 0.6];  snr = -4:10;  n = 1000;  miss = zeros(5,numel(snr));
        pad = [zeros(100,1); x(1:400); zeros(100,1)];
        for i = 1:numel(snr)
            for k = 1:n
                y = noisy(pad, snr(i));
                for j = 1:5
                    q = o;  q.threshold = th(j);  [ok, d] = stf_detect(y, q);
                    miss(j,i) = miss(j,i) + ~(ok && d > 101-48 && d <= 101+112);
                end
            end
        end
        miss = 100*miss/n;
        tf = 0.05:0.05:0.6;  events = zeros(size(tf));  above = events;  nBlock = 100;  len = 1e6;  total = 0;
        for b = 1:nBlock                             % noise only
            [~, ~, M] = stf_detect(randn(s,len,1) + 1j*randn(s,len,1), o);
            total = total + numel(M);
            for j = 1:numel(tf)
                a = M > tf(j);  above(j) = above(j) + sum(a);
                e = diff([0; a; 0]);  runs = find(e == -1) - find(e == 1);
                events(j) = events(j) + sum(runs >= o.nConsec);
            end
        end
        fprintf('Missed %% (rows: threshold %s)\n', mat2str(th));  disp([snr; miss]);
        fprintf('th %.2f: P(M>th) %.2e theory %.2e, false alarms %d in %.2e samples\n', ...
            [tf; above/total; (1-tf).^(o.L-1); events; total*ones(size(tf))]);
        blue = [0.68 0.83 0.98; c(2,:); 0.42 0.66 0.94; 0.10 0.35 0.68; 0.04 0.18 0.40];
        nexttile;  hold on;  grid on;
        for j = 1:5, plot(snr, miss(j,:), '-o', 'Color',blue(j,:), 'LineWidth',2-0.5*(j~=2), 'MarkerFaceColor',blue(j,:), 'MarkerSize',4); end
        xlabel('SNR per sample (dB)');  ylabel('Missed packets (%)');  title('Missed detections');
        names = compose('%.1f', th);  names{2} = '0.3 (ours)';
        lg = legend(names, 'Location','southoutside','Orientation','horizontal');  lg.Title.String = 'Threshold';
        nexttile;  k = events > 0;
        semilogy(tf, (1-tf).^(o.L-1), '--', 'Color',[.5 .5 .5], 'LineWidth',1.5);  hold on;  grid on;
        k1 = above > 0;  semilogy(tf(k1), above(k1)/total, 'o', 'Color',c(1,:), 'MarkerFaceColor',c(1,:));
        semilogy(tf(k), events(k)/total, '-s', 'Color',c(3,:), 'LineWidth',2, 'MarkerFaceColor',c(3,:));
        semilogy(tf(~k), 3/total*ones(1,sum(~k)), 'v', 'Color',c(3,:), 'MarkerSize',7);
        xline(o.threshold, '--', 'Ours', 'HandleVisibility','off');  ylim([1e-9 1]);
        xlabel('Threshold');  ylabel('Probability per noise sample');  title('False alarms on noise alone');
        legend({'One sample above threshold, theory','One sample above threshold, measured','False alarm (16 in a row)','None seen: 95% upper bound'}, 'Location','southoutside','NumColumns',2);
    case 'cfo'
        snr = 0:2:20;  n = 1000;  ec = zeros(n,1);  et = ec;  rc = zeros(size(snr));  rt = rc;  mx = rc;
        for i = 1:numel(snr)
            for k = 1:n
                df = (2*rand(s)-1)*500e3;  y = noisy(shift(x(1:320), df), snr(i));
                g = coarse_cfo(y(17:16+o.coarseLen+16), o);
                ec(k) = g - df;  et(k) = g + fine_cfo(compensate_cfo(y,g,o), 193, o) - df;
            end
            rc(i) = rms(ec);  rt(i) = rms(et);  mx(i) = max(abs(ec));
        end
        fprintf('SNR %2d: coarse RMSE %6.0f Hz, max %6.0f Hz, after fine %5.0f Hz\n', [snr; rc; mx; rt]);
        nexttile;  semilogy(snr, rc/1e3, '-s', 'Color',c(2,:), 'LineWidth',2, 'MarkerFaceColor',c(2,:));  hold on;  grid on;
        semilogy(snr, rt/1e3, '-o', 'Color',c(1,:), 'LineWidth',2, 'MarkerFaceColor',c(1,:));
        plot(10, 10, '_', 10, 3, '_', 'Color',[.2 .2 .2], 'MarkerSize',22, 'LineWidth',2, 'HandleVisibility','off');
        text(10.8, 10, 'our coarse limit');  text(10.8, 3.15, 'our fine limit');
        xlabel('SNR per sample (dB)');  ylabel('CFO error, RMSE (kHz)');  title('CFO accuracy');
        legend({'After coarse','After coarse + fine'}, 'Location','southoutside','Orientation','horizontal');
        nexttile;  semilogy(snr, mx/1e3, '-s', 'Color',c(2,:), 'LineWidth',2, 'MarkerFaceColor',c(2,:));  hold on;  grid on;
        yline(156.25, '--', 'Fine CFO range: 156.25 kHz', 'LineWidth',1.5);  ylim([1 300]);
        xlabel('SNR per sample (dB)');  ylabel('Worst coarse error of 1000 (kHz)');  title('Coarse error stays in the fine range');
    case 'timing'
        snr = -2:2:14;  n = 1000;  N = [1 4 16];  w = zeros(3,numel(snr));  ex = w;  pad = [zeros(100,1); x; zeros(100,1)];
        for i = 1:numel(snr)
            for k = 1:n
                y = noisy(pad, snr(i));
                for j = 1:3
                    d = cp_timing(y, 421, N(j), 8);  w(j,i) = w(j,i) + 100*(abs(d) <= 1)/n;  ex(j,i) = ex(j,i) + 100*(d == 0)/n;
                end
            end
        end
        fprintf('CP timing within 1 sample %% (rows: 1, 4, 16 symbols)\n');  disp([snr; w]);  disp(ex);
        nexttile;  hold on;  grid on;  mark = 'so^';  col = c([2 1 3],:);
        for j = 1:3, plot(snr, w(j,:), ['-' mark(j)], 'Color',col(j,:), 'LineWidth',2, 'MarkerFaceColor',col(j,:)); end
        ylim([0 100]);  xlabel('SNR per sample (dB)');  ylabel('Within 1 sample (%)');  title('CP timing under noise');
        legend({'1 symbol','4 symbols (ours)','16 symbols'}, 'Location','southoutside','Orientation','horizontal');
        ch = default_config().ch;  ch.fading = 'tgn';  ch.snrdB = 20;  ch.cfoHz = 100e3;  late = nan(500,2);  start = late;  models = {'Model-D','Model-F'};
        for m = 1:2
            ch.tgn.model = models{m};  bad = 0;
            for k = 1:500
                [r, truth] = apply_channel(x, ch, k);  [~, ok, info] = ofdm_receive(r, o);  bad = bad + ~ok;
                if ~isempty(info.ltf1), late(k,m) = info.ltf1 - (truth.packetStart + 192);  start(k,m) = info.fftStart - (truth.packetStart + 192 - 16); end
            end
            fprintf('%s: FFT start past the CP end: %.1f%% with LTF timing alone, %.1f%% with the CP correction; earliest start %d\n', ...
                models{m}, 100*mean(late(:,m) > o.backoff), 100*mean(start(:,m) > 16), min(start(:,m)));
            fprintf('%s: failed %d/500, LTF timing min %d max %d, exact %.1f%%, more than %d late %.1f%%\n', models{m}, bad, ...
                min(late(:,m)), max(late(:,m)), 100*mean(late(:,m)==0), o.backoff, 100*mean(late(:,m)>o.backoff));
        end
        lo = min(late(:));  hi = max(late(:));  h = zeros(hi-lo+1,2);
        for m = 1:2, h(:,m) = 100*histcounts(late(:,m), lo-0.5:hi+0.5).'/500; end
        disp([(lo:hi).' h]);
        nexttile;  b = bar(lo:hi, h);  grid on;  b(1).FaceColor = c(1,:);  b(2).FaceColor = c(2,:);
        xline(o.backoff+0.5, '--', 'Late beyond the FFT margin', 'HandleVisibility','off');
        xlabel('LTF timing after the first path (samples)');  ylabel('Packets (%)');  title('LTF timing in TGn fading, 20 dB');
        legend(models, 'Location','southoutside','Orientation','horizontal');
    case 'equalizer'
        ch = default_config().ch;  ch.fading = 'static';  ch.cfoHz = 100e3;  snr = 1:5;  n = 150;  err = zeros(2,5);  bits = err;  m = {'zf','mmse'};
        for i = 1:5
            ch.snrdB = snr(i);
            for j = 1:2
                q = o;  q.equalizer = m{j};
                for k = 1:n
                    r = link_trial(ch, q, 200, k);
                    if ~r.lost, err(j,i) = err(j,i) + r.errors;  bits(j,i) = bits(j,i) + r.bits; end
                end
            end
        end
        fprintf('SNR %d dB: ZF %d errors, MMSE %d errors, of %d and %d bits\n', [snr; err; bits]);
        ber = err./bits;  ber(err == 0) = NaN;
        delete(tl);  f.Position = [0 0 560 430];  ax = axes(f);
        semilogy(ax, snr, ber(2,:), '-s', 'Color',c(2,:), 'LineWidth',5, 'MarkerSize',12);  hold on;  grid on;
        semilogy(ax, snr, ber(1,:), '-o', 'Color',c(1,:), 'LineWidth',2, 'MarkerFaceColor',c(1,:));
        xlabel('SNR per sample (dB)');  ylabel('BER after Viterbi');  title('ZF and MMSE, static multipath');  xticks(snr);
        legend({'MMSE','ZF (ours)'}, 'Location','southoutside','Orientation','horizontal');
    otherwise
        error('ofdm:sweeps:part', 'Unknown part "%s".', part);
end
docs = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))),'docs');
exportgraphics(f, fullfile(docs, ['sweep_' part '.png']), 'Resolution',150);
close(f);
end

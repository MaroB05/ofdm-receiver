function run_constellations()
%RUN_CONSTELLATIONS Constellation figures, saved in docs/.
%   constellation_tx_rx.png: transmitted and received symbols, nine end-to-end cases
%   constellation_steps.png: the same symbols after each receiver step, four cases
%   The steps repeat ofdm_receive with its own functions; an assert checks they agree.
o = rx_config();  base = default_config().ch;
base.fading = 'none';  base.snrdB = Inf;  base.cfoHz = 0;  base.padBefore = 0;
st = RandStream('mt19937ar','Seed',1);
[x, tx] = tx_packet(uint8(randi(st,[0 255],200,1)), [1 0 1 1 1 0 1]);
%        name                             pad   cfo(Hz)  snr  fading
cases = {'1 Ideal',                         0,      0,  Inf, 'none'
         '2 AWGN 15 dB',                    0,      0,   15, 'none'
         '3 Timing offset 537',           537,      0,  Inf, 'none'
         '4 CFO 200 kHz',                   0,  200e3,  Inf, 'none'
         '5 Timing + CFO -310 kHz',       537, -310e3,  Inf, 'none'
         '6 AWGN 15 dB + timing + CFO',   537, -310e3,   15, 'none'
         '7 CFO 600 kHz, 15 dB',          100,  600e3,   15, 'none'
         '8 Multipath + CFO 100 kHz',     100,  100e3,  Inf, 'static'
         '9 TGn fading 20 dB + CFO',      100,  100e3,   20, 'tgn'};
n = size(cases,1);  G = cell(n,7);
for i = 1:n
    ch = base;
    [ch.padBefore, ch.cfoHz, ch.snrdB, ch.fading] = cases{i,2:5};
    [G(i,:), ok] = receiver_steps(apply_channel(x, ch, 1), tx, o);
    evm = 100*sqrt(mean(abs(G{i,7}(:) - tx.symbols(:)).^2));
    fprintf('%-30s CRC ok %d, EVM %.1f%%\n', cases{i,1}, ok, evm);
    cases{i,6} = sprintf('EVM %.1f%%', evm);
end
docs = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))),'docs');
blue = [37 125 224]/255;  orange = [244 114 48]/255;
ideal = [1+1j 1-1j -1+1j -1-1j]/sqrt(2);

f = figure('Visible','off','Color','w','Position',[0 0 1000 1080]);  theme(f,'light');
t = tiledlayout(f,3,3,'TileSpacing','compact','Padding','compact');
for i = 1:n
    a = nexttile;  hold on;
    r = scatter(real(G{i,7}(:)), imag(G{i,7}(:)), 10, blue, 'filled', 'MarkerFaceAlpha',0.35);
    s = plot(real(ideal), imag(ideal), '+', 'Color',orange, 'MarkerSize',13, 'LineWidth',2);
    square_axes(a, 1.8);  title(a, cases(i,[1 6]), 'FontWeight','normal');
end
l = legend([s r], {'Transmitted','Received, after the full receiver'}, 'Orientation','horizontal');
l.Layout.Tile = 'north';
xlabel(t,'In-phase');  ylabel(t,'Quadrature');
exportgraphics(f, fullfile(docs,'constellation_tx_rx.png'), 'Resolution',130);  close(f);

names = {'Transmitted','Received, no sync','Detection, coarse CFO','LTF timing','Fine CFO','Equalized','Pilot phase (final)'};
rows = [1 6 8 9];  label = {'Ideal','AWGN 15 dB, timing, CFO','Multipath, CFO','TGn fading 20 dB, CFO'};
f = figure('Visible','off','Color','w','Position',[0 0 1500 880]);  theme(f,'light');
t = tiledlayout(f,4,7,'TileSpacing','compact','Padding','compact');
for i = 1:4
    for j = 1:7
        a = nexttile;  A = G{rows(i),j};
        if j == 1, scatter(real(A(:)), imag(A(:)), 22, orange, 'filled');
        else, scatter(real(A(:)), imag(A(:)), 5, blue, 'filled', 'MarkerFaceAlpha',0.3); end
        square_axes(a, 2.2);
        if i == 1, title(a, names{j}); end
        if j == 1, ylabel(a, label{i}, 'FontWeight','bold'); end
    end
end
xlabel(t, 'In-phase across, quadrature up. Each blue panel shows every data symbol of one packet.');
exportgraphics(f, fullfile(docs,'constellation_steps.png'), 'Resolution',130);  close(f);
end

function [g, ok] = receiver_steps(r, tx, o)
[~, ok, info] = ofdm_receive(r, o);
[~, d] = stf_detect(r, o);
coarse = coarse_cfo(r(d+16:d+16+o.coarseLen+15), o);
r1 = compensate_cfo(r, coarse, o);
ltf = ltf_timing(r1, d+60, d+260, o);
r2 = compensate_cfo(r, coarse + fine_cfo(r1, ltf, o), o);
start = info.fftStart;                              % includes the CP timing correction
H = channel_estimate(r2, start);
K = tx.nSym;  Y = zeros(64, K+1);
for k = 0:K                                         % SIGNAL symbol, then data
    Y(:,k+1) = fft(r2(start + 144 + 80*k + (0:63)));
end
phi = pilot_phase(Y, H, o.tracking);  before = zeros(48,K);  after = before;
for k = 1:K
    before(:,k) = equalize_symbol(Y(:,k+1), H, 0, 0, o.equalizer);
    after(:,k) = equalize_symbol(Y(:,k+1), H, phi(k+1), 0, o.equalizer);
end
assert(max(abs(after(:) - info.data.symbols(:))) < 1e-9, 'Steps differ from ofdm_receive.');
g = {tx.symbols, raw(r,193,K,o), raw(r1,d+192,K,o), raw(r1,ltf,K,o), raw(r2,ltf,K,o), before, after};
end

function A = raw(r, ltf, K, o)
% FFT of each data symbol, no equalizer, if the first LTF symbol were at ltf.
data = mod(setdiff(-26:26, [-21 -7 0 7 21]), 64) + 1;  A = zeros(48,K);
for k = 1:K
    i = ltf + 144 + 80*k - o.backoff + (0:63);
    Y = fft(r(min(max(i,1), numel(r))));  A(:,k) = Y(data);
end
end

function square_axes(a, L)
set(a, 'XLim',[-L L], 'YLim',[-L L], 'DataAspectRatio',[1 1 1], 'XTick',-1:1, 'YTick',-1:1, ...
    'XGrid','on', 'YGrid','on', 'Box','off', 'FontSize',8);
end

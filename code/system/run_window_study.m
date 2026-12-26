function run_window_study(L, nBlock)
%RUN_WINDOW_STUDY Missed packets and false alarms for STF window L, for the
%   decision matrix. False alarms are counted over nBlock x 10^6 noise samples.
%   run_window_study('receiver', which) runs the whole receiver with the detector
%   settings that keep false alarms rare (which: rows of set below, default all).
%   run_window_study([]) prints how many packets a perfectly synchronized
%   receiver loses instead: missing a packet only matters if it could be decoded.
o = rx_config();
if ischar(L)
    set = [16 0.4; 32 0.3; 32 0.4; 64 0.2; 64 0.3];
    if nargin < 2, nBlock = 1:size(set,1); end
    cases = {'none',2,10; 'none',3,10; 'none',4,10; 'tgn',10,100};  n = 600;
    for j = nBlock
        o.L = set(j,1);  o.threshold = set(j,2);
        for i = 1:size(cases,1)
            ch = default_config().ch;  ch.cfoHz = 100e3;
            [ch.fading, ch.snrdB, bytes] = cases{i,:};  bad = 0;  lost = 0;  e = [];
            for k = 1:n
                st = RandStream('mt19937ar','Seed',1000+k);
                [x, tx] = tx_packet(uint8(randi(st,[0 255],bytes,1)), [1 0 1 1 1 0 1]);
                [r, truth] = apply_channel(x, ch, k);  o.knownLength = numel(tx.psdu);
                [~, ok, info] = ofdm_receive(r, o);  bad = bad + ~ok;
                if isempty(info.start), lost = lost + 1;
                else, e(end+1) = info.cfoCoarse - truth.cfoHz; end %#ok<AGROW>
            end
            fprintf('L=%2d th=%.1f  %-4s %2d dB %3d bytes: failed %5.1f%%, not found %5.1f%%, coarse CFO RMSE %5.1f kHz\n', ...
                o.L, o.threshold, cases{i,:}, 100*bad/n, 100*lost/n, rms(e)/1e3);
        end
    end
    return
end
if nargin < 2, nBlock = 100; end
if isempty(L)
    ch = default_config().ch;  ch.fading = 'none';  ch.cfoHz = 100e3;  o.genie = true;
    for bytes = [10 200]                            % 10 + 4 CRC bytes: ACK-sized frame
        for snr = 0:5
            ch.snrdB = snr;  bad = 0;
            for k = 1:200, bad = bad + ~link_trial(ch, o, bytes, k).ok; end
            fprintf('perfect sync, %3d bytes, %d dB: %5.1f%% of packets fail\n', bytes, snr, bad/2);
        end
    end
    return
end
o.L = L;  th = [0.2 0.3 0.4 0.5 0.6];  snr = [2 3 4 5];  n = 1000;
s = RandStream('mt19937ar','Seed',40);
x = tx_packet(uint8((1:100).'), [1 0 1 1 1 0 1]);  p = mean(abs(x).^2);
pad = [zeros(100,1); x(1:400); zeros(100,1)];  miss = zeros(numel(th), numel(snr));
for i = 1:numel(snr)
    for k = 1:n
        y = pad + sqrt(p/10^(snr(i)/10)/2)*(randn(s,size(pad)) + 1j*randn(s,size(pad)));
        for j = 1:numel(th)
            o.threshold = th(j);  [ok, d] = stf_detect(y, o);
            miss(j,i) = miss(j,i) + ~(ok && d > 101-L-16 && d <= 101+144-L);
        end
    end
end
events = zeros(size(th));
for b = 1:nBlock
    [~, ~, M] = stf_detect(randn(s,1e6,1) + 1j*randn(s,1e6,1), o);
    for j = 1:numel(th)
        e = diff([0; M > th(j); 0]);
        events(j) = events(j) + sum(find(e == -1) - find(e == 1) >= o.nConsec);
    end
end
for j = 1:numel(th)
    fprintf('L=%2d th=%.1f  missed %% at 2/3/4/5 dB: %5.1f %5.1f %5.1f %5.1f   false alarms %d in %.0e samples\n', ...
        L, th(j), 100*miss(j,:)/n, events(j), nBlock*1e6);
end
end

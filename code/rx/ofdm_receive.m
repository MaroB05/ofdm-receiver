function [payload, crcOk, info] = ofdm_receive(rx, o)
%OFDM_RECEIVE Integrated receiver (brief section 3). rx holds one packet.
%   info.status: 'ok' | 'no-detect' | 'no-ltf' | 'bad-signal' | 'crc'
if nargin < 2, o = rx_config(); end
payload = uint8([]);  crcOk = false;
info = struct('status','no-detect', 'start',[], 'cfoCoarse',0, 'cfoFine',0, ...
    'cfo',0, 'ltf1',[], 'cpOffset',[], 'fftStart',[], 'H',[], 'data',[]);
r = fx_input(rx(:), o);
advance = 0;
if isempty(o.genie)
    [found, d] = stf_detect(r, o);                          % 1
    if ~found, return; end
    info.start = d;
    last = d + 16 + o.coarseLen + 15;
    if last > numel(r), return; end
    info.cfoCoarse = coarse_cfo(r(d+16:last), o);           % 2
    r1 = compensate_cfo(r, info.cfoCoarse, o);
    ltf1 = ltf_timing(r1, d+60, d+260, o);                  % 3
    info.status = 'no-ltf';
    if isempty(ltf1), return; end
    info.cfoFine = fine_cfo(r1, ltf1, o);                   % 4
    info.cfo = info.cfoCoarse + info.cfoFine;
    r = compensate_cfo(r, info.cfo, o);
    info.cpOffset = cp_timing(r, ltf1+128, 4, 8, o);        % 5
    % In fading the LTF peak can be late. If the CP says so, start the FFT
    % earlier; never later, which could reach the next symbol.
    advance = min(max(-info.cpOffset, 0), o.maxAdvance);
else
    ltf1 = o.genie.packetStart + 192;
    info.cfo = o.genie.cfoHz;
    r = compensate_cfo(r, info.cfo, o);
end
info.ltf1 = ltf1;
ltf1 = ltf1 - advance;                  % same shift for LTF, SIGNAL and data
info.fftStart = ltf1 - o.backoff;       % FFT window of the first LTF symbol
w = info.fftStart;
if w < 1 || w + 207 > numel(r), info.status = 'no-ltf'; return; end
info.H = channel_estimate(r, w);                            % 6-8
Y1 = fft(r(w:w+63));  Y2 = fft(r(w+64:w+127));
if o.knownChannel, info.H = known_channel(o.genie, o.backoff); end
used = info.H ~= 0;
noiseVar = mean(abs(Y1(used) - Y2(used)).^2) / 2;
[payload, crcOk, info.data] = recover_data(r, ltf1, info.H, noiseVar, o);  % 9
if crcOk, info.status = 'ok';
elseif isempty(info.data.bits), info.status = 'bad-signal';
else, info.status = 'crc';
end
end

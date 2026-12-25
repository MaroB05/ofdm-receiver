function [payload, crcOk, info] = recover_data(r, ltf1, H, noiseVar, o)
%RECOVER_DATA Task 7. SIGNAL and DATA fields. ltf1: start of the first long
%   symbol; SIGNAL's cyclic prefix begins 128 samples later.
payload = uint8([]);  crcOk = false;
info = struct('length',[], 'bits',[], 'symbols',[], 'signalOk',false);
sym = @(n) fft(r(ltf1 + 128 + 80*n + 16 - o.backoff + (0:63)));
Y0 = sym(0);
[X, csi] = equalize_symbol(Y0, H, pilot_phase(Y0, H, 'symbol'), noiseVar, o.equalizer);
sig = decode_symbols(real(X).*csi, 48, 'term');
len = sum(sig(6:17).' .* 2.^(0:11));
info.signalOk = mod(sum(sig(1:18)),2) == 0 && isequal(sig(1:4).', [0 1 0 1]);
if ~isempty(o.knownLength), len = o.knownLength;
elseif ~info.signalOk || len < 5, return;
end
info.length = len;
nSym = ceil((16 + 8*len + 6)/48);
if ltf1 + 128 + 80*(nSym+1) - o.backoff - 1 > numel(r), return; end
Y = zeros(64, nSym+1);  Y(:,1) = Y0;
for n = 1:nSym, Y(:,n+1) = sym(n); end
phi = pilot_phase(Y, H, o.tracking);
soft = zeros(96, nSym);  info.symbols = zeros(48, nSym);
for n = 1:nSym
    [X, csi] = equalize_symbol(Y(:,n+1), H, phi(n+1), noiseVar, o.equalizer);
    info.symbols(:,n) = X;
    soft(:,n) = reshape([real(X).*csi, imag(X).*csi].', [], 1);
end
bits = decode_symbols(soft(:), 96, 'trunc');
% SERVICE is 16 zeros before scrambling: pick the seed that matches them best,
% which tolerates a few decoding errors there.
persistent T                       % first 16 scrambler outputs of all seeds
if isempty(T)
    T = zeros(16,127);
    for k = 1:127
        [~, T(:,k)] = scramble_bits(zeros(16,1), bitget(k, 7:-1:1));
    end
end
[~, k] = min(sum(T ~= bits(1:16), 1));
[~, seq] = scramble_bits(zeros(size(bits)), bitget(k, 7:-1:1));
plain = double(xor(bits, seq));
info.bits = plain(16 + (1:8*len));
psdu = uint8(2.^(0:7) * reshape(info.bits, 8, [])).';
payload = psdu(1:end-4);
crcOk = isequal(psdu(end-3:end), crc32_ieee(payload));
end

function [payload, crcOk] = ideal_decode(x)
%IDEAL_DECODE Test-only decoder: perfect timing, no channel, hard decisions.
trellis = poly2trellis(7,[133 171]);
carriers = mod(setdiff(-26:26,[-21 -7 0 7 21]),64) + 1;

S = demod(x(321:400), carriers);
sig = decode(deinterleave(double(real(S) > 0), 48), trellis);
assert(mod(sum(sig(1:18)),2) == 0, 'SIGNAL parity error');
len = sum(sig(6:17)' .* 2.^(0:11));

nSym = ceil((16 + 8*len + 6)/48);
D = demod(x(400 + (1:80*nSym)), carriers);
hard = reshape([real(D(:)) > 0, imag(D(:)) > 0].', [], 1);
bits = decode(deinterleave(double(hard), 96), trellis);

st = bits(1:7)';                       % SERVICE zeros expose the scrambler output
state = fliplr(st);                    % register [x1..x7] after 7 steps
seq = zeros(size(bits)); seq(1:7) = st;
for n = 8:numel(bits)
    b = xor(state(7), state(4));
    seq(n) = b;
    state = [b state(1:6)];
end
plain = xor(bits, seq);
psdu = uint8(2.^(0:7) * reshape(double(plain(16 + (1:8*len))), 8, []))';
payload = psdu(1:end-4);
crcOk = isequal(psdu(end-3:end), crc32_ieee(payload));
end

function D = demod(x, carriers)
x = reshape(x, 80, []);
X = fft(x(17:80,:));
D = X(carriers,:);
end

function bits = decode(coded, trellis)
bits = vitdec(coded, trellis, min(35, numel(coded)/2), 'trunc', 'hard');
end

function out = deinterleave(in, n)
k = (0:n-1)';
blocks = reshape(in, n, []);
out = reshape(blocks((n/16)*mod(k,16) + floor(k/16) + 1, :), [], 1);
end

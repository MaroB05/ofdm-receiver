function [out, seq] = scramble_bits(in, seed)
%SCRAMBLE_BITS 802.11a frame-synchronous scrambler, x^7 + x^4 + 1 (17.3.5.4).
%   seed is the initial state [x7 x6 x5 x4 x3 x2 x1]. The same call
%   descrambles. seq is the scrambling sequence.
x = fliplr(reshape(double(seed),1,[]));   % x(i) is register x^i
period = zeros(127,1);
for n = 1:127
    b = xor(x(7), x(4));
    period(n) = b;
    x = [b x(1:6)];
end
seq = period(mod((0:numel(in)-1)', 127) + 1);
out = double(xor(in(:), seq));
end

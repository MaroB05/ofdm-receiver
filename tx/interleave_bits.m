function out = interleave_bits(coded, nCbps, nBpsc)
%INTERLEAVE_BITS Two-step block interleaver, one block per symbol (eq. 15-17).
k = (0:nCbps-1)';
i = (nCbps/16)*mod(k,16) + floor(k/16);
s = max(nBpsc/2, 1);
j = s*floor(i/s) + mod(i + nCbps - floor(16*i/nCbps), s);
blocks = reshape(coded, nCbps, []);
out = zeros(size(blocks));
out(j+1,:) = blocks;
out = out(:);
end

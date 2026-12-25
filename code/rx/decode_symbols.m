function bits = decode_symbols(soft, nCbps, mode)
%DECODE_SYMBOLS Task 7. De-interleave soft values (positive = 1) and Viterbi.
k = (0:nCbps-1).';
j = (nCbps/16)*mod(k,16) + floor(k/16) + 1;     % s = 1 for BPSK and QPSK
blocks = reshape(soft, nCbps, []);
c = reshape(blocks(j,:), [], 1);
c = c / max(max(abs(c)), eps);
tb = min(96, numel(c)/2);
bits = vitdec(-c, poly2trellis(7,[133 171]), tb, mode, 'unquant');
end

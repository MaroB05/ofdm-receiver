function [X, csi] = equalize_symbol(Y, H, phi, noiseVar, method)
%EQUALIZE_SYMBOL Task 6. Common-phase correction by phi, then ZF or MMSE.
%   phi: from pilot_phase. noiseVar: per FFT bin.
data  = mod(setdiff(-26:26, [-21 -7 0 7 21]), 64) + 1;
Y = Y(data) * exp(-1j*phi);
H = H(data);
g = max(abs(H).^2, 1e-20);
if strcmp(method, 'mmse')
    X = conj(H).*Y ./ (g + noiseVar);
else
    X = conj(H).*Y ./ g;
end
csi = g;                       % reliability weight for the Viterbi decoder
end

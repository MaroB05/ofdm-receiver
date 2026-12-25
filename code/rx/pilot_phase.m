function phi = pilot_phase(Y, H, method)
%PILOT_PHASE Common phase of each symbol from the 4 pilots.
%   Y: 64-by-(K) spectra of symbols 0..K-1 (0 = SIGNAL). Returns 1-by-K.
%   'fit': residual CFO makes the phase linear in time, so fit a line over the
%   whole packet (averages pilot noise). 'symbol': each symbol on its own.
pilot = mod([-21 -7 7 21], 64) + 1;
K = size(Y,2);
ref = H(pilot) .* ([1;1;1;-1] * pilot_polarity(0:K-1));
z = sum(Y(pilot,:) .* conj(ref), 1);
if strcmp(method, 'symbol') || K < 3
    phi = angle(z);
else
    n = (0:K-1).';  w = abs(z(:));
    A = [ones(K,1) n];
    c = (A .* w) \ (unwrap(angle(z(:))) .* w);
    phi = (A*c).';
end
end

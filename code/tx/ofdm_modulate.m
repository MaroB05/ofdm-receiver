function x = ofdm_modulate(syms48, n)
%OFDM_MODULATE Pilots, 64-point IFFT and 16-sample CP (17.3.5.8-17.3.5.9).
%   syms48: 48-by-K data symbols; n: K symbol indices for the pilot polarity.
dataCarriers  = setdiff(-26:26, [-21 -7 0 7 21]);
pilotCarriers = [-21 -7 7 21];
X = zeros(64, size(syms48,2));
X(mod(dataCarriers,64)+1, :)  = syms48;
X(mod(pilotCarriers,64)+1, :) = [1; 1; 1; -1] * reshape(pilot_polarity(n), 1, []);
useful = ifft(X);
x = reshape([useful(49:64,:); useful], [], 1);
end

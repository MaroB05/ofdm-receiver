function e = fft_window_error(y, symbols, starts)
%FFT_WINDOW_ERROR Largest symbol error for each FFT start position.
%   y: received packet starting at sample 1, no CFO. symbols: transmitted QPSK
%   symbols, 48-by-K. starts: FFT start in samples after the CP begins, used for
%   both the LTF and the data. Uses the first 8 data symbols.
e = zeros(size(starts));
for i = 1:numel(starts)
    H = channel_estimate(y, 193 - 16 + starts(i));
    for n = 1:8
        Y = fft(y(401 + 80*(n-1) + starts(i) + (0:63)));
        X = equalize_symbol(Y, H, 0, 0, 'zf');
        e(i) = max(e(i), max(abs(X - symbols(:,n))));
    end
end
end

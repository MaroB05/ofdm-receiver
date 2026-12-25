function H = channel_estimate(r, d)
%CHANNEL_ESTIMATE Task 6. LS estimate averaged over both long symbols.
%   d: start of the FFT window of the first one (1-based).
r = r(:);
[~, ref] = build_preamble();
Y = (fft(r(d:d+63)) + fft(r(d+64:d+127))) / 2;
H = zeros(64,1);
a = ref.ltfFreq ~= 0;
H(a) = Y(a) ./ ref.ltfFreq(a);
end

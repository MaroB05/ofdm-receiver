function H = known_channel(truth, backoff)
%KNOWN_CHANNEL True response of a fixed channel on the active subcarriers.
%   Replaces the LTF estimate in the "known channel" BER reference.
%   truth: from apply_channel. backoff: samples the FFT window starts early.
h = truth.pathGains(1,:) * truth.filterCoefficients;
k = (0:63).';
[~, ref] = build_preamble();
H = exp(-2j*pi*k*((0:numel(h)-1) - truth.filterDelay + backoff)/64) * h.';
H(ref.ltfFreq == 0) = 0;
end

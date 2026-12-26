function [off, M] = cp_timing(r, start, nSym, search, o)
%CP_TIMING Task 5. start: expected 1-based index of the first CP sample of a
%   symbol train. Returns the offset in [-search, search] with the largest CP
%   correlation, averaged over up to nSym symbols (fewer if r ends earlier; 0 if
%   none fits). o: rx_config, needed only for fixed point.
if nargin < 5, o.fx = []; end
r = r(:);  offs = -search:search;  M = zeros(size(offs));
nSym = min(nSym, floor((numel(r) - (start + search) + 1) / 80));
off = 0;
if nSym < 1, return; end
for i = 1:numel(offs)
    idx = start + offs(i) + 80*(0:nSym-1) + (0:15).';
    if idx(1) < 1, continue; end
    a = r(idx(:));  b = r(idx(:)+64);
    P  = fx_fmt(sum(fx_fmt(b.*conj(a), o, 'prod')), o, 'acc');
    E1 = fx_fmt(sum(fx_fmt(abs(a).^2, o, 'prod')), o, 'acc');
    E2 = fx_fmt(sum(fx_fmt(abs(b).^2, o, 'prod')), o, 'acc');
    den = fx_fmt(E1*E2, o, 'sq');
    M(i) = fx_fmt(fx_fmt(real(P)^2 + imag(P)^2, o, 'sq') / max(den, eps), o, 'ratio');
end
[~, k] = max(M);
off = offs(k);
end

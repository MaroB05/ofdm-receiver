function [off, M] = cp_timing(r, start, nSym, search)
%CP_TIMING Task 5. start: expected 1-based index of the first CP sample of a
%   symbol train. Returns the offset in [-search, search] with the largest CP
%   correlation, averaged over nSym symbols. Used to check the LTF timing.
r = r(:);  offs = -search:search;  M = zeros(size(offs));
for i = 1:numel(offs)
    idx = start + offs(i) + 80*(0:nSym-1) + (0:15).';
    if idx(1) < 1 || idx(end)+64 > numel(r), continue; end
    a = r(idx(:));  b = r(idx(:)+64);
    M(i) = abs(sum(b.*conj(a)))^2 / max(sum(abs(a).^2)*sum(abs(b).^2), eps);
end
[~, k] = max(M);
off = offs(k);
end

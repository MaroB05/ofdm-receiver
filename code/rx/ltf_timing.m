function [d, metric, pk] = ltf_timing(r, from, to, o)
%LTF_TIMING Task 3. Cross-correlates with the known long symbol and returns the
%   start of the FIRST one in [from, to]. Adding the correlations at d and d+64
%   removes the ambiguity between the two identical symbols.
%   pk = |correlation| at d and d+64.
r = r(:);
[~, ref] = build_preamble();
t = ref.ltfTime / max(abs(ref.ltfTime)) * 0.999;
if ~isempty(o.fx), t = fx_q(t, o.fx.coef); end
from = max(from, 1);  to = min(to, numel(r) - 127);
if to < from, d = [];  metric = [];  pk = [];  return; end
c = filter(conj(flipud(t)), 1, r(from : to+127));
c = fx_fmt(c(64:end), o, 'acc');            % c(k): correlation at from+k-1
n = to - from + 1;
metric = abs(c(1:n)).^2 + abs(c(65:64+n)).^2;
[~, k] = max(metric);
d = from + k - 1;
pk = abs(c([k k+64]));
end

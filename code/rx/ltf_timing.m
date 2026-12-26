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
n = to - from + 1;
if isempty(o.fx)
    c = filter(conj(flipud(t)), 1, r(from : to+127));
    c = c(64:end);                          % c(k): correlation at from+k-1
else                                        % quantize every product, then the sum
    seg = r(from-1 + (1:n+64) + (0:63).');
    c = fx_q(sum(fx_q(seg .* conj(t), o.fx.prod), 1), o.fx.acc).';
end
p = fx_fmt(real(c).^2 + imag(c).^2, o, 'sq');
metric = fx_fmt(p(1:n) + p(65:64+n), o, 'sq');
[~, k] = max(metric);
d = from + k - 1;
pk = abs(c([k k+64]));
end

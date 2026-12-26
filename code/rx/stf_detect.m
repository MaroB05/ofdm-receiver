function [found, d, M, P] = stf_detect(r, o)
%STF_DETECT Task 1. d is the 1-based index where M(d) first stays above the
%   threshold for o.nConsec samples (brief 4.1 formulas, lag 16).
r = r(:);  L = o.L;
a = r(1:end-16);  b = r(17:end);
pr = b.*conj(a);  e1 = abs(a).^2;  e2 = abs(b).^2;
if ~isempty(o.fx)
    pr = fx_q(pr, o.fx.prod);  e1 = fx_q(e1, o.fx.prod);  e2 = fx_q(e2, o.fx.prod);
end
w = ones(L,1);
P = filter(w,1,pr);  E1 = filter(w,1,e1);  E2 = filter(w,1,e2);
P = P(L:end);  E1 = E1(L:end);  E2 = E2(L:end);
if ~isempty(o.fx)
    P = fx_q(P, o.fx.acc);  E1 = fx_q(E1, o.fx.acc);  E2 = fx_q(E2, o.fx.acc);
end
den = E1.*E2;
M = zeros(size(den));
ok = E1 > 1e-9 & E2 > 1e-9;                % safe for zero or very low energy
M(ok) = abs(P(ok)).^2 ./ den(ok);
power = fx_fmt(real(P).^2 + imag(P).^2, o, 'sq');  % hardware form: no division
limit = fx_fmt(fx_fmt(o.threshold, o, 'coef') * fx_fmt(den, o, 'sq'), o, 'sq');
above = ok & (power > limit);
run = filter(ones(o.nConsec,1), 1, double(above));
k = find(run >= o.nConsec, 1);
found = ~isempty(k);
d = [];
if found, d = k - o.nConsec + 1; end
end

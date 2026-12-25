function y = fx_q(x, fmt)
%FX_Q Round to nearest and saturate to [W F]; fmt = [] leaves x unchanged.
if isempty(fmt), y = x; return; end
s = 2^fmt(2);  hi = 2^(fmt(1)-1) - 1;  lo = -hi - 1;
q = @(v) min(max(round(v*s), lo), hi) / s;
if isreal(x), y = q(x); else, y = complex(q(real(x)), q(imag(x))); end
end

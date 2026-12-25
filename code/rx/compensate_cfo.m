function y = compensate_cfo(r, df, o)
%COMPENSATE_CFO Derotate by df Hz; NCO with a sine table in fixed point.
r = r(:);  n = (0:numel(r)-1).';
if isempty(o.fx)
    y = r .* exp(-1j*2*pi*df*n/o.fs);
else
    N = 2^o.fx.nco;  A = 2^o.fx.lut;
    step = round(df/o.fs*N);
    addr = floor(mod(n*step, N) / (N/A));
    ph = fx_q(exp(-1j*2*pi*addr/A), o.fx.coef);
    y = fx_q(r.*ph, o.fx.in);
end
end

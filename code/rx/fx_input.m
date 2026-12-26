function r = fx_input(r, o)
%FX_INPUT Ideal gain to RMS fx.agcRms, then the input quantizer. No change in
%   floating point.
if isempty(o.fx), return; end
g = o.fx.agcRms / max(sqrt(mean(abs(r).^2)), eps);
r = fx_q(r*g, o.fx.in);
end

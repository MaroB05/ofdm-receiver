function y = fx_fmt(x, o, name)
%FX_FMT Quantize x to format o.fx.(name); unchanged in floating point.
if isempty(o.fx), y = x; else, y = fx_q(x, o.fx.(name)); end
end

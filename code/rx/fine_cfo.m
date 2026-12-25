function df = fine_cfo(r, d, o)
%FINE_CFO Task 4. d: 1-based start of the first 64-sample LTF symbol.
%   Range +/- fs/128 = 156.25 kHz.
r = r(:);
pr = fx_fmt(r(d+64:d+127).*conj(r(d:d+63)), o, 'prod');
P = fx_fmt(sum(pr), o, 'acc');
df = o.fs/(2*pi*64) * fx_angle(P, o.fx);
end

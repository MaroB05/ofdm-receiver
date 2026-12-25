function df = coarse_cfo(seg, o)
%COARSE_CFO Task 2. seg: STF samples. Range +/- fs/32 = 625 kHz.
seg = seg(:);
pr = fx_fmt(seg(17:end).*conj(seg(1:end-16)), o, 'prod');
P = fx_fmt(sum(pr), o, 'acc');
df = o.fs/(2*pi*16) * fx_angle(P, o.fx);
end

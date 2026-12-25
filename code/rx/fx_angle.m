function a = fx_angle(z, fx)
%FX_ANGLE Phase of z; CORDIC vectoring when fixed point is selected.
if isempty(fx), a = angle(z); return; end
x = real(z);  y = imag(z);  a = 0;
if x < 0
    a = pi*(2*(y >= 0) - 1);  x = -x;  y = -y;
end
for i = 0:fx.cordic-1
    d = 2*(y >= 0) - 1;
    [x, y] = deal(x + d*y*2^-i, y - d*x*2^-i);
    a = a + d*atan(2^-i);
end
end

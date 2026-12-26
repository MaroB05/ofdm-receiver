function a = fx_angle(z, fx)
%FX_ANGLE Phase of z; CORDIC vectoring when fixed point is selected.
%   Fixed point: z is first shifted by a power of two so that its larger part is
%   in [0.5, 1). x, y, the angle and the arctangent table then all use fx.ang.
if isempty(fx), a = angle(z); return; end
x = real(z);  y = imag(z);  a = 0;
big = max(abs(x), abs(y));
if big == 0, return; end
[~, e] = log2(big);
x = fx_q(x*2^-e, fx.ang);  y = fx_q(y*2^-e, fx.ang);
if x < 0
    a = fx_q(pi*(2*(y >= 0) - 1), fx.ang);  x = -x;  y = -y;
end
for i = 0:fx.cordic-1
    d = 2*(y >= 0) - 1;
    [x, y] = deal(x + d*fx_q(y*2^-i, fx.ang), y - d*fx_q(x*2^-i, fx.ang));
    a = a + d*fx_q(atan(2^-i), fx.ang);
end
end

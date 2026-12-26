function fx = fx_config(W)
%FX_CONFIG Fixed-point formats as [wordLength fracBits], signed two's complement.
%   Rounding is to nearest; overflow saturates.
if nargin < 1, W = 12; end
fx.in    = [W, W-1];    % received and derotated samples, Q1.(W-1)
fx.prod  = [W+4, W+2];  % correlator products, Q2
fx.acc   = [W+8, W-1];  % accumulators: 8 integer bits cover 128 terms
fx.coef  = [W, W-1];    % LTF reference and NCO sine/cosine table
fx.sq    = [2*W+8, 2*W-2]; % squared magnitudes and energy products, range +/-512
fx.ratio = [W, W-1];    % CP metric (divider output, 0 to 1)
fx.ang   = [W+4, W+1];  % CORDIC x, y and angle, range +/-4
fx.nco   = 24;          % phase accumulator bits (1.2 Hz resolution)
fx.lut   = 10;          % sine table address bits
fx.cordic = 14;         % CORDIC iterations for the phase estimate
fx.agcRms = 0.25;       % input scaled to this RMS (clips 12 dB above; sq overflows from about +6 dB)
end

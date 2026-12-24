function [y, fade] = fade_custom(x, c, seed)
%FADE_CUSTOM Rayleigh or Rician multipath with user-defined paths.
%   c.delays (s), c.gainsdB, c.dopplerHz, c.kFactor ([] = Rayleigh; a value
%   is the linear K-factor of the first path).
args = {'SampleRate',20e6, 'PathDelays',reshape(c.delays,1,[]), ...
    'AveragePathGains',reshape(c.gainsdB,1,[]), 'NormalizePathGains',true, ...
    'MaximumDopplerShift',c.dopplerHz, 'RandomStream','mt19937ar with seed', ...
    'Seed',seed, 'PathGainsOutputPort',true};
if isempty(c.kFactor)
    chan = comm.RayleighChannel(args{:});
else
    chan = comm.RicianChannel(args{:}, 'KFactor',c.kFactor);
end
[y, fade] = run_fading_object(chan, x);
fade.pathDelays = reshape(c.delays,1,[]);
end

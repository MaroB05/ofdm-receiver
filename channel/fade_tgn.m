function [y, fade] = fade_tgn(x, c, seed)
%FADE_TGN Indoor fading from the IEEE 802.11 TGn models (Model-A to Model-F).
%   c.model, c.speedKmh, c.distanceM. The same seed repeats the same channel.
chan = wlanTGnChannel('SampleRate',20e6, 'CarrierFrequency',5.25e9, ...
    'DelayProfile',c.model, 'EnvironmentalSpeed',c.speedKmh, ...
    'TransmitReceiveDistance',c.distanceM, 'LargeScaleFadingEffect','None', ...
    'RandomStream','mt19937ar with seed', 'Seed',seed, 'PathGainsOutputPort',true);
[y, fade] = run_fading_object(chan, x);
fade.pathDelays = info(chan).PathDelays;
end

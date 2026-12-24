function [y, fade] = fade_static(x, s)
%FADE_STATIC Fixed multipath: s.delays (samples) and s.gains (complex).
h = accumarray(s.delays(:)+1, s.gains(:));
y = filter(h, 1, [x; zeros(numel(h)-1,1)]);
fade.filterDelay = 0;
fade.pathDelays = reshape(s.delays,1,[])/20e6;
fade.pathGains = reshape(s.gains,1,[]);
fade.filterCoefficients = double((0:numel(h)-1) == s.delays(:));
end

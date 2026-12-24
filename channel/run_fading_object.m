function [y, fade] = run_fading_object(chan, x)
%RUN_FADING_OBJECT Filter x through a toolbox fading object and flush its delay.
details = info(chan);
F = details.ChannelFilterCoefficients;
[y, gains] = chan([x; zeros(size(F,2)-1,1)]);
fade.filterDelay = details.ChannelFilterDelay;
fade.pathGains = gains(:,:,1,1);
fade.filterCoefficients = F;
end

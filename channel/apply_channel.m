function [rx, truth] = apply_channel(x, ch, packetIndex)
%APPLY_CHANNEL Timing offset -> fading -> CFO -> AWGN, at 20 MHz.
%   ch is the channel part of default_config(). packetIndex (1, 2, ...)
%   selects an independent channel and noise realization for each packet;
%   the same ch and packetIndex always give the same output.
%   truth holds the values a receiver should estimate. packetStart is the
%   1-based index of the first packet sample at zero path delay. The exact
%   impulse response at output sample n is pathGains(n,:)*filterCoefficients
%   (pathGains has a single row when the channel is fixed).
validate_channel_config(ch);
stream = RandStream('Threefry', 'Seed',ch.seed);
stream.Substream = 2*packetIndex - 1;
fadingSeed = randi(stream, [0 2^31-1]);

padded = [zeros(ch.padBefore,1); x; zeros(ch.padAfter,1)];
switch char(ch.fading)
    case 'none'
        y = padded;
        fade = struct('filterDelay',0, 'pathDelays',0, 'pathGains',1, 'filterCoefficients',1);
    case 'static'
        [y, fade] = fade_static(padded, ch.static);
    case 'tgn'
        [y, fade] = fade_tgn(padded, ch.tgn, fadingSeed);
    case 'custom'
        [y, fade] = fade_custom(padded, ch.custom, fadingSeed);
    otherwise
        error('ofdm:config:fading', 'Unknown fading mode "%s".', ch.fading);
end

if ch.cfoHz ~= 0
    y = frequencyOffset(y, 20e6, ch.cfoHz);
end

% SNR refers to the transmitted packet's average power, so it does not
% change when the packet fades.
noiseVar = 0;
if isfinite(ch.snrdB)
    signalPower = mean(abs(x).^2);
    noiseVar = signalPower/10^(ch.snrdB/10);
    stream.Substream = 2*packetIndex;
    y = awgn(y, ch.snrdB, 10*log10(signalPower), stream);
end
rx = y;

truth.packetStart = ch.padBefore + fade.filterDelay + 1;
truth.cfoHz = ch.cfoHz;
truth.snrdB = ch.snrdB;
truth.noiseVar = noiseVar;
truth.pathDelays = fade.pathDelays;
truth.pathGains = fade.pathGains;
truth.filterDelay = fade.filterDelay;
truth.filterCoefficients = fade.filterCoefficients;
end

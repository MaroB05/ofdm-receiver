function cfg = default_config()
%DEFAULT_CONFIG Default transmitter and channel settings.
%   Change any field, then call validate_config(cfg).

% Transmitter
projectRoot = fileparts(fileparts(fileparts(mfilename('fullpath'))));
cfg.tx.inputFile     = fullfile(projectRoot,'data','input.txt');
cfg.tx.payloadBytes  = 1000;              % text bytes per packet, 1-4091
cfg.tx.scramblerSeed = [1 0 1 1 1 0 1];   % [x7 ... x1], not all zero

% Channel: timing offset -> fading -> CFO -> AWGN
cfg.ch.padBefore = 100;                   % timing offset in samples
cfg.ch.padAfter  = 100;
cfg.ch.fading    = 'tgn';                 % 'none' | 'static' | 'tgn' | 'custom'

cfg.ch.static.delays = [0 3 7];           % samples
cfg.ch.static.gains  = [1 0.5 0.25];      % complex, used as given

cfg.ch.tgn.model     = 'Model-D';         % indoor office; Model-A to Model-F
cfg.ch.tgn.speedKmh  = 1.2;
cfg.ch.tgn.distanceM = 10;

cfg.ch.custom.delays    = [];             % seconds; required in 'custom' mode
cfg.ch.custom.gainsdB   = [];             % one per delay
cfg.ch.custom.dopplerHz = 0;
cfg.ch.custom.kFactor   = [];             % [] = Rayleigh, value = Rician

cfg.ch.cfoHz = 0;
cfg.ch.snrdB = 20;                        % per time sample; Inf = no noise
cfg.ch.seed  = 1;
end

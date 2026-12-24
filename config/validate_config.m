function validate_config(cfg)
%VALIDATE_CONFIG Raise ofdm:config:<field> for the first invalid setting.
%   Only the settings of the active fading mode are checked.

tx = cfg.tx;
check(ischar(tx.inputFile) || isStringScalar(tx.inputFile), ...
    'inputFile', 'must be a file name');
check(isWhole(tx.payloadBytes) && tx.payloadBytes >= 1 && tx.payloadBytes <= 4091, ...
    'payloadBytes', 'must be a whole number from 1 to 4091');
s = tx.scramblerSeed;
check((isnumeric(s) || islogical(s)) && numel(s) == 7 && all(s == 0 | s == 1) && any(s), ...
    'scramblerSeed', 'must be 7 bits that are not all zero');

ch = cfg.ch;
check(isWhole(ch.padBefore) && ch.padBefore >= 0, 'padBefore', 'must be a whole number >= 0');
check(isWhole(ch.padAfter) && ch.padAfter >= 0, 'padAfter', 'must be a whole number >= 0');
check(isRealScalar(ch.cfoHz) && isfinite(ch.cfoHz), 'cfoHz', 'must be a finite number');
check(isRealScalar(ch.snrdB) && ~isnan(ch.snrdB) && ch.snrdB > -Inf, ...
    'snrdB', 'must be a number, or Inf for no noise');
check(isWhole(ch.seed) && ch.seed >= 0 && ch.seed < 2^32, ...
    'seed', 'must be a whole number from 0 to 2^32-1');
check((ischar(ch.fading) || isStringScalar(ch.fading)) && ...
    any(strcmp(ch.fading, {'none','static','tgn','custom'})), ...
    'fading', 'must be ''none'', ''static'', ''tgn'' or ''custom''');

switch char(ch.fading)
    case 'static'
        c = ch.static;
        check(isDelayList(c.delays) && all(c.delays == round(c.delays)), ...
            'static', 'delays must be whole numbers of samples >= 0');
        check(isnumeric(c.gains) && numel(c.gains) == numel(c.delays) && all(isfinite(c.gains)), ...
            'static', 'gains must have one finite value per delay');
    case 'tgn'
        c = ch.tgn;
        check(any(strcmp(c.model, compose('Model-%s', ('A':'F')'))), ...
            'tgn', 'model must be Model-A to Model-F');
        check(isRealScalar(c.speedKmh) && c.speedKmh > 0 && isfinite(c.speedKmh), ...
            'tgn', 'speedKmh must be positive');
        check(isRealScalar(c.distanceM) && c.distanceM > 0 && isfinite(c.distanceM), ...
            'tgn', 'distanceM must be positive');
    case 'custom'
        c = ch.custom;
        check(isDelayList(c.delays), 'custom', 'delays must be a list of seconds >= 0');
        check(isnumeric(c.gainsdB) && isreal(c.gainsdB) && ...
            numel(c.gainsdB) == numel(c.delays) && all(isfinite(c.gainsdB)), ...
            'custom', 'gainsdB must have one finite value per delay');
        check(isRealScalar(c.dopplerHz) && c.dopplerHz >= 0 && isfinite(c.dopplerHz), ...
            'custom', 'dopplerHz must be >= 0');
        check(isempty(c.kFactor) || (isRealScalar(c.kFactor) && c.kFactor > 0 && isfinite(c.kFactor)), ...
            'custom', 'kFactor must be [] or a positive number');
end
end

function check(ok, field, message)
if ~ok
    error(['ofdm:config:' field], 'Invalid setting "%s": %s.', field, message);
end
end

function ok = isRealScalar(v)
ok = isnumeric(v) && isreal(v) && isscalar(v);
end

function ok = isWhole(v)
ok = isRealScalar(v) && isfinite(v) && v == round(v);
end

function ok = isDelayList(v)
ok = isnumeric(v) && isreal(v) && ~isempty(v) && isvector(v) && all(isfinite(v)) && all(v >= 0);
end

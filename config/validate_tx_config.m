function validate_tx_config(tx)
%VALIDATE_TX_CONFIG Raise ofdm:config:<field> for an invalid transmitter setting.
check(ischar(tx.inputFile) || isStringScalar(tx.inputFile), ...
    'inputFile', 'must be a file name');
check(isWhole(tx.payloadBytes) && tx.payloadBytes >= 1 && tx.payloadBytes <= 4091, ...
    'payloadBytes', 'must be a whole number from 1 to 4091');
s = tx.scramblerSeed;
check((isnumeric(s) || islogical(s)) && numel(s) == 7 && all(s == 0 | s == 1) && any(s), ...
    'scramblerSeed', 'must be 7 bits that are not all zero');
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

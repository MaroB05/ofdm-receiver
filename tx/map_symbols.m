function syms = map_symbols(bits, nBpsc)
%MAP_SYMBOLS BPSK (nBpsc = 1) or QPSK (nBpsc = 2) mapping (Tables 81-83).
switch nBpsc
    case 1
        syms = 2*bits - 1;
    case 2
        % The custom order is needed: qammod's default Gray order differs from 802.11.
        syms = qammod(bits, 4, [1 0 3 2], 'InputType','bit', 'UnitAveragePower',true);
    otherwise
        error('ofdm:tx:modulation', 'Only BPSK (1) and QPSK (2) are supported.');
end
end

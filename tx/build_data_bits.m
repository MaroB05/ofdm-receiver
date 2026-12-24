function [bits, nSym] = build_data_bits(psdu, seed)
%BUILD_DATA_BITS Scrambled DATA field for 12 Mbit/s (17.3.5.1-17.3.5.4).
%   SERVICE (16 zeros) + PSDU + tail (6) + pad, a multiple of 48 bits.
nDbps = 48;
used = 16 + 8*numel(psdu) + 6;
nSym = ceil(used/nDbps);
raw = zeros(nSym*nDbps, 1);
raw(16 + (1:8*numel(psdu))) = bytes_to_bits(psdu);
bits = scramble_bits(raw, seed);
bits(used-5:used) = 0;   % the tail must be zero after scrambling
end

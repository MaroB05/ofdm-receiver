function bits = build_signal_bits(lengthBytes, rateBits)
%BUILD_SIGNAL_BITS The 24 SIGNAL bits, not scrambled (17.3.4).
%   rateBits is R1-R4 from Table 80; the default is 12 Mbit/s.
if nargin < 2
    rateBits = [0 1 0 1];
end
head = [rateBits(:); 0; bitget(lengthBytes, 1:12)'];   % LENGTH is LSB first
bits = [head; mod(sum(head),2); zeros(6,1)];           % even parity, then tail
end

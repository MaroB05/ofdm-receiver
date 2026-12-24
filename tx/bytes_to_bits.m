function bits = bytes_to_bits(bytes)
%BYTES_TO_BITS Column of bits, bit 0 of each byte first (17.3.5.4).
b = reshape(uint8(bytes),1,[]);
bits = double(reshape(bitget(repmat(b,8,1), repmat((1:8)',1,numel(b))), [], 1));
end

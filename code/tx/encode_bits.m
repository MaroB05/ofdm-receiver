function coded = encode_bits(bits)
%ENCODE_BITS Rate 1/2, K = 7 convolutional code, 133/171 octal (17.3.5.5).
persistent trellis
if isempty(trellis)
    trellis = poly2trellis(7, [133 171]);
end
coded = convenc(bits, trellis);
end

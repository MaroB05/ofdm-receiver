function fcs = crc32_ieee(bytes)
%CRC32_IEEE IEEE 802 CRC-32 of a byte vector, as 4 bytes, low byte first.
persistent table
if isempty(table)
    table = zeros(256,1,'uint32');
    for k = 0:255
        c = uint32(k);
        for b = 1:8
            if bitand(c,1)
                c = bitxor(bitshift(c,-1), uint32(hex2dec('EDB88320')));
            else
                c = bitshift(c,-1);
            end
        end
        table(k+1) = c;
    end
end
crc = intmax('uint32');
for v = reshape(uint32(bytes),1,[])
    crc = bitxor(bitshift(crc,-8), table(bitand(bitxor(crc,v),255) + 1));
end
crc = bitxor(crc, intmax('uint32'));
fcs = uint8(bitand(bitshift(crc, [0; -8; -16; -24]), 255));
end

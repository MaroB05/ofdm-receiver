function [x, info] = tx_packet(payload, seed)
%TX_PACKET One 12 Mbit/s 802.11a packet as 20 MHz complex baseband samples.
%   payload: 1-4091 bytes; a CRC-32 is appended to form the PSDU.
%   info holds the intermediate signals for tests and BER measurement.
if numel(payload) < 1 || numel(payload) > 4091
    error('ofdm:tx:payloadSize', 'Payload must be 1 to 4091 bytes, got %d.', numel(payload));
end
payload = uint8(payload(:));
info.psdu = [payload; crc32_ieee(payload)];
info.psduBits = bytes_to_bits(info.psdu);

[info.dataBits, info.nSym] = build_data_bits(info.psdu, seed);
info.codedBits = encode_bits(info.dataBits);
info.symbols = reshape(map_symbols(interleave_bits(info.codedBits, 96, 2), 2), 48, []);

signal = map_symbols(interleave_bits(encode_bits(build_signal_bits(numel(info.psdu))), 48, 1), 1);
x = [build_preamble(); ofdm_modulate([signal info.symbols], 0:info.nSym)];
end

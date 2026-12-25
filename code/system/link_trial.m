function s = link_trial(ch, o, payloadBytes, k)
%LINK_TRIAL One packet through transmitter, channel and receiver.
st = RandStream('mt19937ar','Seed',1000+k);
payload = uint8(randi(st, [0 255], payloadBytes, 1));
[x, tx] = tx_packet(payload, [1 0 1 1 1 0 1]);
[rx, truth] = apply_channel(x, ch, k);
if ~isempty(o.genie), o.genie = truth; end
o.knownLength = numel(tx.psdu);
[~, crcOk, info] = ofdm_receive(rx, o);
s.lost = isempty(info.data) || isempty(info.data.bits);
s.bits = 8*payloadBytes;
s.errors = 0;
if ~s.lost
    s.errors = sum(info.data.bits(1:s.bits) ~= tx.psduBits(1:s.bits));
end
s.ok = crcOk;
s.cfoError = info.cfo - truth.cfoHz;
s.timingError = NaN;
if ~isempty(info.ltf1), s.timingError = info.ltf1 - (truth.packetStart + 192); end
end

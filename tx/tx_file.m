function packets = tx_file(txCfg)
%TX_FILE Split a file into packets and modulate each one.
%   The file is read as raw bytes, so any text encoding is preserved.
validate_tx_config(txCfg);
f = fopen(txCfg.inputFile, 'r');
if f < 0
    error('ofdm:tx:fileNotFound', 'Cannot open input file "%s".', txCfg.inputFile);
end
closer = onCleanup(@() fclose(f));
bytes = fread(f, Inf, '*uint8');
if isempty(bytes)
    error('ofdm:tx:emptyFile', 'Input file "%s" is empty.', txCfg.inputFile);
end
n = ceil(numel(bytes)/txCfg.payloadBytes);
packets = repmat(struct('x',[],'info',[],'payload',[]), n, 1);
for k = 1:n
    last = min(k*txCfg.payloadBytes, numel(bytes));
    packets(k).payload = bytes((k-1)*txCfg.payloadBytes+1 : last);
    [packets(k).x, packets(k).info] = tx_packet(packets(k).payload, txCfg.scramblerSeed);
end
end

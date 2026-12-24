classdef tEndToEnd < matlab.unittest.TestCase
    properties (TestParameter)
        payloadBytes = {50, 1000};
    end
    methods (Static)
        function cfg = config()
            cfg = default_config();
            root = fileparts(fileparts(mfilename('fullpath')));
            cfg.tx.inputFile = fullfile(root, 'input.txt');
        end
    end
    methods (Test)
        function testFileIdealChannel(t, payloadBytes)
            cfg = t.config();
            cfg.tx.payloadBytes = payloadBytes;
            cfg.ch.fading = 'none'; cfg.ch.snrdB = Inf;
            validate_config(cfg);
            packets = tx_file(cfg.tx);
            got = cell(numel(packets),1);
            for k = 1:numel(packets)
                [rx, truth] = apply_channel(packets(k).x, cfg.ch, k);
                [got{k}, ok] = ideal_decode(rx(truth.packetStart:end));
                t.verifyTrue(ok);
            end
            f = fopen(cfg.tx.inputFile,'r'); want = fread(f,Inf,'*uint8'); fclose(f);
            t.verifyEqual(vertcat(got{:}), want);
        end
        function testDefaultConfigRuns(t)
            cfg = t.config();
            packets = tx_file(cfg.tx);
            for k = 1:numel(packets)
                [rx, truth] = apply_channel(packets(k).x, cfg.ch, k);
                t.verifyTrue(all(isfinite(rx)));
                t.verifyGreaterThan(numel(rx), truth.packetStart + numel(packets(k).x) - 1);
            end
        end
    end
end

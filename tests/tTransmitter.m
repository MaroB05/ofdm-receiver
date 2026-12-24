classdef tTransmitter < matlab.unittest.TestCase
    properties (TestParameter)
        size_ = struct('n1',[1 560],'n100',[100 1840],'n1000',[1000 13840],'n4091',[4091 55040]);
        payloadBytes = {1, 7, 100, 1000};
    end
    methods
        function cfg = fileConfig(t, bytes, payloadBytes)
            folder = t.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            cfg = default_config().tx;
            cfg.inputFile = fullfile(folder,'in.txt');
            cfg.payloadBytes = payloadBytes;
            f = fopen(cfg.inputFile,'w'); fwrite(f, bytes, 'uint8'); fclose(f);
        end
    end
    methods (Test)
        function testAgainstToolbox(t, size_)
            n = size_(1);
            s = RandStream('mt19937ar','Seed',n);
            [x, info] = tx_packet(uint8(randi(s,[0 255],n,1)), [1 1 0 0 0 0 0]);
            ref = wlanWaveformGenerator(info.psduBits, wlanNonHTConfig('MCS',2,'PSDULength',n+4), ...
                'WindowTransitionTime',0,'ScramblerInitialization',96);
            t.verifySize(x, [size_(2) 1]);
            t.verifyLessThan(max(abs(x*64/sqrt(52) - ref)), 1e-10);
        end
        function testInfoSizes(t)
            [~, info] = tx_packet(uint8((1:100)'), [1 0 1 1 1 0 1]);
            t.verifyEqual(info.nSym, 18);
            t.verifyEqual(numel(info.psdu), 104);
            t.verifySize(info.dataBits, [864 1]);
            t.verifySize(info.codedBits, [1728 1]);
            t.verifySize(info.symbols, [48 18]);
        end
        function testRoundTrip(t, payloadBytes)
            bytes = [unicode2native(char([1605 1585 1581 1576 1575]),'UTF-8')'; ...
                     uint8([13;10]); uint8((0:255)')];
            packets = tx_file(t.fileConfig(bytes, payloadBytes));
            got = cell(numel(packets),1);
            for k = 1:numel(packets)
                [got{k}, ok] = ideal_decode(packets(k).x);
                t.verifyTrue(ok);
                t.verifyEqual(got{k}, packets(k).payload);
            end
            t.verifyEqual(vertcat(got{:}), bytes);
        end
        function testExactMultiple(t)
            t.verifyNumElements(tx_file(t.fileConfig(zeros(200,1),100)), 2);
        end
        function testShortLast(t)
            packets = tx_file(t.fileConfig(zeros(201,1),100));
            t.verifyNumElements(packets, 3);
            t.verifySize(packets(3).payload, [1 1]);
        end
        function testMissingFile(t)
            cfg = default_config().tx;
            cfg.inputFile = 'no_such_file.txt';
            t.verifyError(@() tx_file(cfg), 'ofdm:tx:fileNotFound');
        end
        function testEmptyFile(t)
            cfg = t.fileConfig([], 100);
            t.verifyError(@() tx_file(cfg), 'ofdm:tx:emptyFile');
        end
        function testInvalidSettingsRejected(t)
            % Without this check, 2.5 bytes per packet silently loses text.
            cfg = t.fileConfig(zeros(21,1), 2.5);
            t.verifyError(@() tx_file(cfg), 'ofdm:config:payloadBytes');
            cfg.payloadBytes = 10; cfg.scramblerSeed = zeros(1,7);
            t.verifyError(@() tx_file(cfg), 'ofdm:config:scramblerSeed');
        end
        function testPayloadSize(t)
            seed = [1 0 1 1 1 0 1];
            t.verifyError(@() tx_packet(zeros(4092,1,'uint8'),seed), 'ofdm:tx:payloadSize');
            t.verifyError(@() tx_packet(zeros(0,1,'uint8'),seed), 'ofdm:tx:payloadSize');
        end
        function testCrcDetectsError(t)
            x = tx_packet(uint8('a test payload of some length')', [1 0 1 1 1 0 1]);
            x(481:560) = 0;
            [~, ok] = ideal_decode(x);
            t.verifyFalse(ok);
        end
    end
end

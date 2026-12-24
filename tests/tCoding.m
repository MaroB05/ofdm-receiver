classdef tCoding < matlab.unittest.TestCase
    properties (TestParameter)
        psduSize = struct('b5',[5 2],'b104',[104 18],'b1004',[1004 168],'b4095',[4095 683]);
    end
    methods (Test)
        function testDataLength(t, psduSize)
            [bits, nSym] = build_data_bits(zeros(psduSize(1),1,'uint8'), [1 0 1 1 1 0 1]);
            t.verifyEqual(nSym, psduSize(2));
            t.verifySize(bits, [48*nSym 1]);
        end
        function testTailZeroedAndPadScrambled(t)
            seed = [1 0 1 1 1 0 1];
            bits = build_data_bits(repmat(uint8(255),104,1), seed);
            [~, seq] = scramble_bits(zeros(864,1), seed);
            t.verifyEqual(bits(1:16), seq(1:16));               % SERVICE is all zeros
            t.verifyEqual(bits(17:848), 1 - seq(17:848));       % PSDU is all ones
            t.verifyEqual(bits(849:854), zeros(6,1));           % tail
            t.verifyEqual(bits(855:864), seq(855:864));         % pad
        end
        function testSignalAnnexG(t)
            bits = build_signal_bits(100, [1 0 1 1]);
            t.verifyEqual(bits, vec('101100010011000000000000'));                        % G.7
            coded = encode_bits(bits);
            t.verifyEqual(coded, vec('110100011010000100000010001111100111000000000000')); % G.8
            t.verifyEqual(interleave_bits(coded,48,1), ...
                vec('100101001101000000010100100000110010010010010100'));                 % G.9
        end
        function testSignal12Mbps(t)
            t.verifyEqual(build_signal_bits(104), vec('010100001011000001000000'));
        end
        function testInterleaverQpsk(t)
            s = RandStream('mt19937ar','Seed',2);
            coded = double(randi(s,[0 1],3*96,1));
            t.verifyEqual(interleave_bits(coded,96,2), double(wlanBCCInterleave(coded,'Non-HT',96)));
        end
        function testQpskMap(t)
            t.verifyEqual(map_symbols([0 0 0 1 1 0 1 1]',2), ...
                [-1-1j; -1+1j; 1-1j; 1+1j]/sqrt(2), 'AbsTol', 1e-12);
        end
        function testBpskMap(t)
            t.verifyEqual(map_symbols([0 1]',1), [-1; 1]);
        end
    end
end

function b = vec(text)
b = double(text == '1')';
end

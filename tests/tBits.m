classdef tBits < matlab.unittest.TestCase
    methods (Test)
        function testCrcCheckValue(t)
            % The standard CRC-32 check value, CBF43926, low byte first.
            t.verifyEqual(crc32_ieee(uint8('123456789')'), uint8([0x26 0x39 0xF4 0xCB]'));
        end
        function testBitOrder(t)
            t.verifyEqual(bytes_to_bits(uint8([1;128])), [1 0 0 0 0 0 0 0 0 0 0 0 0 0 0 1]');
        end
        function testScramblerAllOnes(t)
            % IEEE Std 802.11a-1999, 17.3.5.4
            want = ['0000111011110010110010010000001000100110001011101011011000001100' ...
                    '110101001110011110110100001010101111101001010001101110001111111'];
            [~, seq] = scramble_bits(zeros(127,1), ones(1,7));
            t.verifyEqual(seq, double(want == '1')');
        end
        function testScramblerAnnexG(t)
            % Table G.15
            [~, seq] = scramble_bits(zeros(32,1), [1 0 1 1 1 0 1]);
            t.verifyEqual(seq, double('01101100000110011010100111001111' == '1')');
        end
        function testScramblerSeedOrder(t)
            % The Annex G seed is a palindrome, so it cannot detect a reversed register.
            [~, seq] = scramble_bits(zeros(16,1), [1 1 0 0 0 0 0]);
            t.verifyEqual(seq, double('1100110101001110' == '1')');
        end
        function testScramblerInverse(t)
            s = RandStream('mt19937ar','Seed',1);
            in = double(randi(s,[0 1],500,1));
            seed = [0 1 1 0 1 0 0];
            t.verifyEqual(scramble_bits(scramble_bits(in,seed),seed), in);
        end
    end
end

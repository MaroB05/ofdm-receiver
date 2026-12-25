classdef tReceiver < matlab.unittest.TestCase
    % Independent tests for Tasks 1-7 and the integrated receiver.
    methods (Test)
        function testDetectPacketAndZeros(t)
            x = build_preamble();
            [found, d] = stf_detect([zeros(100,1); x], rx_config());
            t.verifyTrue(found);
            t.verifyTrue(d > 60 && d < 140);
            [found, ~, M] = stf_detect(zeros(500,1), rx_config());
            t.verifyFalse(found);
            t.verifyTrue(all(isfinite(M)));
        end
        function testCoarseCfo(t)
            x = build_preamble();  n = (0:159).';
            for f = [0 -600e3 -100e3 250e3 600e3]
                got = coarse_cfo(x(1:160).*exp(2j*pi*f*n/20e6), rx_config());
                t.verifyEqual(got, f, 'AbsTol', 1e-6);
            end
        end
        function testLtfTiming(t)
            x = [zeros(57,1); build_preamble(); zeros(50,1)];
            t.verifyEqual(ltf_timing(x, 150, 350, rx_config()), 57+193);
        end
        function testFineCfo(t)
            x = build_preamble();  n = (0:319).';
            for f = [-150e3 0 40e3 150e3]
                got = fine_cfo(x.*exp(2j*pi*f*n/20e6), 193, rx_config());
                t.verifyEqual(got, f, 'AbsTol', 1e-6);
            end
        end
        function testCpTiming(t)
            bits = double(mod((1:576).', 7) > 2);          % 6 QPSK symbols
            x = ofdm_modulate(reshape(map_symbols(bits, 2), 48, []), 1:6);
            x = [zeros(20,1); x; zeros(20,1)];             % true start is 21
            t.verifyEqual(cp_timing(x, 24, 4, 8), -3);
        end
        function testChannelEstimate(t)
            x = build_preamble();  h = [1; 0; 0.4j; 0; 0.2];
            y = filter(h, 1, x);
            H = channel_estimate(y, 193);
            want = fft(h, 64);  used = H ~= 0;
            t.verifyEqual(H(used), want(used), 'AbsTol', 1e-10);
        end
        function testReceiverEndToEnd(t)
            payload = uint8(mod((1:300).', 251));
            x = tx_packet(payload, [1 0 1 1 1 0 1]);
            n = (0:numel(x)+299).';
            y = [zeros(200,1); x; zeros(100,1)] .* exp(2j*pi*230e3*n/20e6);
            [got, ok] = ofdm_receive(y);
            t.verifyTrue(ok);
            t.verifyEqual(got, payload);
            o = rx_config();  o.fx = fx_config(12);
            [~, ok] = ofdm_receive(y, o);
            t.verifyTrue(ok);
        end
        function testQuantizer(t)
            t.verifyEqual(fx_q(2, [8 7]), 127/128);
            t.verifyEqual(fx_q(-2, [8 7]), -1);
            t.verifyEqual(fx_q(0.3, [8 7]), 38/128);
        end
    end
end

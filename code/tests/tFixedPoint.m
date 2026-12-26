classdef tFixedPoint < matlab.unittest.TestCase
    % Each fixed-point block (W = 12) against floating point on the same input.
    methods (Static)
        function [y, o, f] = signal(seed, snrdB)
            % Noisy packet after the input quantizer; packet starts at sample 101.
            x = tx_packet(uint8((1:100).'), [1 0 1 1 1 0 1]);
            s = RandStream('mt19937ar','Seed',seed);
            y = [zeros(100,1); x; zeros(100,1)] .* exp(2j*pi*100e3*(0:numel(x)+199).'/20e6);
            y = y + sqrt(mean(abs(x).^2)/10^(snrdB/10)/2)*(randn(s,size(y)) + 1j*randn(s,size(y)));
            f = rx_config();  o = f;  o.fx = fx_config(12);  y = fx_input(y, o);
        end
        function d = snr_of(ref, got)
            d = 10*log10(sum(abs(ref).^2) / sum(abs(got - ref).^2));
        end
    end
    methods (Test)
        function testRoundingAndSaturation(t)
            t.verifyEqual(fx_q(0.27, [8 7]), 35/128);        % 34.56 rounds up
            t.verifyEqual(fx_q(-0.27, [8 7]), -35/128);
            t.verifyEqual(fx_q([5 -5], [8 7]), [127/128 -1]); % saturates, no wrap
            t.verifyEqual(fx_q(5-5j, [8 7]), 127/128-1j);
        end
        function testInputLevel(t)
            [y, o] = tFixedPoint.signal(31, 20);
            t.verifyEqual(sqrt(mean(abs(y).^2)), o.fx.agcRms, 'RelTol', 0.01);
            t.verifyEqual(y*2^11, round(y*2^11));
        end
        function testCordic(t)
            % Error at most the last rotation angle plus one rounding (half an LSB)
            % for each of the 14 iterations and the start value, in x, y and angle.
            fx = fx_config(12);  s = RandStream('mt19937ar','Seed',32);
            lsb = 2^-fx.ang(2);  limit = atan(2^-(fx.cordic-1)) + 15*lsb;
            z = 10.^(4*rand(s,2000,1)-2) .* exp(2j*pi*rand(s,2000,1));
            for k = 1:numel(z)
                a = fx_angle(z(k), fx);
                t.assertLessThan(abs(angle(exp(1j*(a - angle(z(k)))))), limit);
                t.assertEqual(a/lsb, round(a/lsb));
            end
            t.verifyEqual(fx_angle(0, fx), 0);
        end
        function testNco(t)
            % Analysis: a 1024-entry table gives about 55 dB, below the 12-bit limit.
            % A fixed phase is removed first, as the channel estimate would.
            o = rx_config();  f = o;  o.fx = fx_config(12);  r = 0.5*ones(4000,1);
            for df = [-600e3 1234.5 310e3]
                a = compensate_cfo(r, df, f);  b = compensate_cfo(r, df, o);
                b = b * exp(-1j*angle(a'*b));
                t.verifyGreaterThan(tFixedPoint.snr_of(a, b), 50);
            end
        end
        function testDetection(t)
            for k = 1:100
                [y, o, f] = tFixedPoint.signal(100+k, 5);
                [a, da] = stf_detect(y, f);  [b, db] = stf_detect(y, o);
                t.verifyEqual(b, a);
                if a && b, t.verifyLessThanOrEqual(abs(db - da), 2); end
            end
            t.verifyFalse(stf_detect(zeros(500,1), o));
        end
        function testCfoEstimates(t)
            % Quantization may add at most 100 Hz, far below the noise error (kHz).
            for k = 1:50
                [y, o, f] = tFixedPoint.signal(200+k, 10);
                t.verifyEqual(coarse_cfo(y(117:228), o), coarse_cfo(y(117:228), f), 'AbsTol', 100);
                t.verifyEqual(fine_cfo(y, 293, o), fine_cfo(y, 293, f), 'AbsTol', 100);
            end
        end
        function testTiming(t)
            same = 0;
            for k = 1:100
                [y, o, f] = tFixedPoint.signal(300+k, 5);
                y = compensate_cfo(y, 100e3, f);
                t.verifyEqual(ltf_timing(y, 201, 401, o), 293);
                same = same + (cp_timing(y, 421, 4, 8, o) == cp_timing(y, 421, 4, 8, f));
            end
            t.verifyGreaterThanOrEqual(same, 95);
        end
        function testReceiverMatchesFloat(t)
            % Same packets and noise: the CRC result may differ in at most 2 of 100.
            ch = default_config().ch;  ch.fading = 'none';  ch.cfoHz = 100e3;  ch.snrdB = 5;
            f = rx_config();  o = f;  o.fx = fx_config(12);  differ = 0;
            for k = 1:100
                a = link_trial(ch, f, 200, k);  b = link_trial(ch, o, 200, k);
                differ = differ + (a.ok ~= b.ok);
            end
            t.verifyLessThanOrEqual(differ, 2);
        end
    end
end

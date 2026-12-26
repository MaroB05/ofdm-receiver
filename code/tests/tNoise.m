classdef tNoise < matlab.unittest.TestCase
    % Phase I algorithms under noise, and agreement of the timing stages. The
    % limits are the proposed [P] marks in planning/REQUIREMENTS.md; the brief
    % gives no numbers. SNR is per time sample.
    methods (Static)
        function [x, noisy, s] = setup(seed)
            x = tx_packet(uint8((1:100).'), [1 0 1 1 1 0 1]);
            s = RandStream('mt19937ar','Seed',seed);  p = mean(abs(x).^2);
            noisy = @(y, snr) y + sqrt(p/10^(snr/10)/2)*(randn(s,size(y)) + 1j*randn(s,size(y)));
        end
    end
    methods (Test)
        function testMissedDetections(t)
            % Brief 4.1. At most 1% missed at 5 dB. Found means on the STF plateau,
            % or up to one window before the packet.
            [x, noisy] = tNoise.setup(21);  o = rx_config();  missed = 0;
            y = [zeros(200,1); x(1:400); zeros(100,1)];
            for k = 1:1000
                [ok, d] = stf_detect(noisy(y, 5), o);
                missed = missed + ~(ok && d > 201-48 && d <= 201+112);
            end
            t.verifyLessThanOrEqual(missed, 10);
        end
        function testFalseAlarms(t)
            % Brief 4.1. No detection in 10^6 samples of noise alone.
            s = RandStream('mt19937ar','Seed',22);
            for k = 1:10
                t.verifyFalse(stf_detect(randn(s,1e5,1) + 1j*randn(s,1e5,1), rx_config()));
            end
        end
        function testShortBurstIsNotAPacket(t)
            % Brief 4.1: use the plateau. A 24-sample piece of the STF often lifts M(d)
            % above the threshold, but not for 16 samples in a row: never a packet.
            s = RandStream('mt19937ar','Seed',23);  o = rx_config();  x = build_preamble();
            above = 0;
            for k = 1:200
                y = 0.02*(randn(s,400,1) + 1j*randn(s,400,1));
                y(201:224) = y(201:224) + x(1:24);
                [found, ~, M] = stf_detect(y, o);
                t.assertFalse(found);
                above = above + (max(M) > o.threshold);
            end
            t.verifyGreaterThan(above, 20);         % otherwise the test shows nothing
        end
        function testCoarseCfoAccuracy(t)
            % Brief 4.2. RMSE at most 10 kHz at 10 dB.
            [x, noisy, s] = tNoise.setup(24);  e = zeros(500,1);
            for k = 1:500
                f = (2*rand(s)-1)*500e3;
                y = noisy(x(1:160).*exp(2j*pi*f*(0:159).'/20e6), 10);
                e(k) = coarse_cfo(y(17:128), rx_config()) - f;
            end
            t.verifyLessThanOrEqual(rms(e), 10e3);
        end
        function testLtfTimingAccuracy(t)
            % Brief 4.3. Exact in at least 99% of packets at 5 dB.
            [x, noisy] = tNoise.setup(25);  exact = 0;  y = [zeros(100,1); x];
            for k = 1:500, exact = exact + (ltf_timing(noisy(y,5), 201, 401, rx_config()) == 293); end
            t.verifyGreaterThanOrEqual(exact, 495);
        end
        function testCpTimingAccuracy(t)
            % Brief 4.5. Within 1 sample in at least 95% of packets at 5 dB.
            [x, noisy] = tNoise.setup(26);  near = 0;
            for k = 1:500, near = near + (abs(cp_timing(noisy(x,5), 321, 4, 8)) <= 1); end
            t.verifyGreaterThanOrEqual(near, 475);
        end
        function testCpTimingShortSignal(t)
            % Fewer symbols than asked for: use those that fit; none: report 0.
            x = tx_packet(uint8(1), [1 0 1 1 1 0 1]);       % SIGNAL + 2 data symbols
            t.verifyEqual(cp_timing([x; zeros(8,1)], 324, 4, 8), -3);
            t.verifyEqual(cp_timing(x(1:360), 321, 4, 8), 0);
        end
        function testTimingStagesAgree(t)
            % Brief 5: LTF and CP timing are consistent. At 8 dB they must agree
            % within the 3-sample FFT margin in every packet, and the FFT must start
            % inside the CP (10 to 16 samples after the CP begins).
            [x, noisy] = tNoise.setup(27);  n = 200;  gap = zeros(n,1);  s = gap;
            y = [zeros(100,1); x; zeros(100,1)];
            for k = 1:n
                [~, ~, info] = ofdm_receive(noisy(y, 8));
                gap(k) = info.cpOffset;  s(k) = info.fftStart - (293 - 16);
            end
            t.verifyLessThanOrEqual(max(abs(gap)), 3);
            t.verifyGreaterThanOrEqual(min(s), 10);
            t.verifyLessThanOrEqual(max(s), 16);
        end
        function testCpTimingCorrectsLateLtf(t)
            % A stronger second path makes the LTF timing late. CP timing sees the
            % first path too and must move the FFT earlier, never later.
            x = tx_packet(uint8((1:100).'), [1 0 1 1 1 0 1]);
            h = [0.9; zeros(4,1); 1];
            [~, ok, info] = ofdm_receive([zeros(100,1); filter(h,1,x); zeros(100,1)]);
            t.verifyTrue(ok);
            t.verifyEqual(info.ltf1, 293 + 5);
            t.verifyLessThan(info.cpOffset, 0);
            t.verifyEqual(info.fftStart, 298 - 3 - min(-info.cpOffset, 3));
        end
    end
end

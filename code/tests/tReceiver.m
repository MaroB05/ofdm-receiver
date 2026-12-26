classdef tReceiver < matlab.unittest.TestCase
    % Independent tests for Tasks 1-7 and the integrated receiver.
    methods (Static)
        function y = shift(x, f)
            y = x .* exp(2j*pi*f*(0:numel(x)-1).'/20e6);
        end
        function y = noisy(y, packet, snrdB, s)
            % snrdB is per time sample, relative to the packet's average power.
            sigma = sqrt(mean(abs(packet).^2)/10^(snrdB/10)/2);
            y = y + sigma*(randn(s,size(y)) + 1j*randn(s,size(y)));
        end
    end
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
        function testFineCfoIgnoresGuardInterval(t)
            % Brief 4.4: the correlation starts at the first LTF symbol, not in the
            % guard interval, so noise in the guard must not change the estimate.
            s = RandStream('mt19937ar','Seed',6);
            x = tx_packet(uint8((1:100).'), [1 0 1 1 1 0 1]);
            x(161:192) = 0.08*(randn(s,32,1) + 1j*randn(s,32,1));
            y = [zeros(100,1); x; zeros(100,1)];
            y = y .* exp(2j*pi*100e3*(0:numel(y)-1).'/20e6);
            [~, ~, info] = ofdm_receive(y);
            t.verifyEqual(info.ltf1, 293);
            t.verifyEqual(info.cfo, 100e3, 'AbsTol', 1);
        end
        function testFadingPacketFailures(t)
            % Starting fine CFO in the guard interval lost 7 of these same
            % 100 TGn Model-D packets at 10 dB. Allow two more.
            baseline = 7;
            ch = default_config().ch;
            ch.fading = 'tgn';  ch.tgn.model = 'Model-D';  ch.cfoHz = 100e3;  ch.snrdB = 10;
            failed = 0;
            for k = 1:100
                r = link_trial(ch, rx_config(), 100, k);
                failed = failed + ~r.ok;
            end
            t.verifyLessThanOrEqual(failed, baseline + 2);
        end
        function testCoarseCompensation(t)
            % Brief 4.2: compensation must reduce the residual CFO.
            x = tx_packet(uint8((1:100).'), [1 0 1 1 1 0 1]);  o = rx_config();
            for f = [-600e3 200e3 600e3]
                y = t.shift(x, f);
                z = compensate_cfo(y, coarse_cfo(y(1:160), o), o);
                t.verifyLessThan(abs(coarse_cfo(z(1:160), o)), 1);
                t.verifyEqual(z, x, 'AbsTol', 1e-6);
            end
        end
        function testCoarseCfoOutsideRange(t)
            % Brief 4.2: beyond +/-625 kHz the estimate wraps by 1250 kHz.
            x = build_preamble();
            t.verifyEqual(coarse_cfo(t.shift(x(1:160), 700e3), rx_config()), -550e3, 'AbsTol', 1);
            t.verifyEqual(coarse_cfo(t.shift(x(1:160), -700e3), rx_config()), 550e3, 'AbsTol', 1);
        end
        function testSecondLtfSymbol(t)
            % Brief 4.3: the second long symbol starts 64 samples after the first.
            x = tx_packet(uint8((1:100).'), [1 0 1 1 1 0 1]);
            [d, ~, pk] = ltf_timing([zeros(57,1); x], 150, 350, rx_config());
            t.verifyEqual(d, 57+193);
            t.verifyEqual(pk(2), pk(1), 'RelTol', 1e-9);
            t.verifyGreaterThan(pk(1), 0);
        end
        function testFineCfoImprovesOnCoarse(t)
            % Brief 4.4: residual CFO is in range after the coarse stage, and the
            % fine stage reduces it further. The 3 kHz limit is ours.
            x = tx_packet(uint8((1:100).'), [1 0 1 1 1 0 1]);
            s = RandStream('mt19937ar','Seed',7);
            coarse = zeros(100,1);  total = coarse;
            for k = 1:100
                [~, ~, info] = ofdm_receive(t.noisy(t.shift([zeros(100,1); x; zeros(100,1)], 200e3), x, 10, s));
                coarse(k) = info.cfoCoarse - 200e3;  total(k) = info.cfo - 200e3;
            end
            t.verifyLessThan(max(abs(coarse)), 156.25e3);
            t.verifyLessThan(rms(total), rms(coarse));
            t.verifyLessThan(rms(total), 3e3);
        end
        function testCpMetricPeaks(t)
            % Brief 4.5: over the timing region the metric is 1 at each symbol
            % boundary, 80 samples apart, and nowhere else.
            x = tx_packet(uint8((1:100).'), [1 0 1 1 1 0 1]);
            [~, M] = cp_timing(x, 401+80, 1, 100);
            t.verifyEqual(find(M > 1-1e-9) - 101, [-80 0 80]);
        end
        function testFftWindowPositions(t)
            % Brief 4.5: with a delay spread of D samples the FFT may start D to 16
            % samples after the CP begins (17-D positions) without interference.
            [x, tx] = tx_packet(uint8((1:100).'), [1 0 1 1 1 0 1]);
            for D = [0 3 7 12 16]
                h = zeros(D+1,1);  h(1) = 1;  h(end) = h(end) + 0.5;
                e = fft_window_error(filter(h,1,x), tx.symbols, 0:20);
                t.verifyEqual(find(e < 1e-10) - 1, D:16, sprintf('D = %d', D));
            end
        end
        function testChannelEstimateUnderNoise(t)
            % Brief 4.6: the error falls with SNR, and averaging the two long
            % symbols halves it (3 dB).
            x = build_preamble();  h = [1; 0; 0.4j; 0; 0.2];  y = filter(h,1,x);
            [~, ref] = build_preamble();  want = fft(h,64);  a = ref.ltfFreq ~= 0;
            s = RandStream('mt19937ar','Seed',8);  snr = [0 5 10 20];  one = zeros(1,4);  two = one;
            for i = 1:4
                for k = 1:300
                    z = t.noisy(y, x, snr(i), s);
                    H = channel_estimate(z, 193);  Y = fft(z(193:256));
                    two(i) = two(i) + mean(abs(H(a) - want(a)).^2)/300;
                    one(i) = one(i) + mean(abs(Y(a)./ref.ltfFreq(a) - want(a)).^2)/300;
                end
            end
            t.verifyTrue(all(diff(two) < 0));
            t.verifyEqual(10*log10(one./two), [3 3 3 3], 'AbsTol', 0.4);
        end
        function testEqualizedSymbols(t)
            % Brief 4.6: equalized symbols match the transmitted ones without noise,
            % and EVM falls as SNR rises. The 15% limit at 20 dB is ours.
            [x, tx] = tx_packet(uint8((1:100).'), [1 0 1 1 1 0 1]);
            y = t.shift([zeros(100,1); filter([1;0;0;0.5;0;0;0;0.25],1,x); zeros(100,1)], 100e3);
            [~, ~, info] = ofdm_receive(y);
            t.verifyEqual(info.data.symbols, tx.symbols, 'AbsTol', 1e-6);
            s = RandStream('mt19937ar','Seed',9);  snr = [10 15 20 25];  evm = zeros(1,4);
            for i = 1:4
                for k = 1:50
                    [~, ~, info] = ofdm_receive(t.noisy(t.shift([zeros(100,1); x; zeros(100,1)], 100e3), x, snr(i), s));
                    evm(i) = evm(i) + mean(abs(info.data.symbols(:) - tx.symbols(:)).^2)/50;
                end
            end
            evm = 100*sqrt(evm);
            t.verifyTrue(all(diff(evm) < 0));
            t.verifyLessThan(evm(3), 15);
        end
        function testMmseWeighting(t)
            % Weighted by its own csi, MMSE gives the Viterbi decoder the same soft
            % values as ZF; only the symbols themselves are scaled differently.
            s = RandStream('mt19937ar','Seed',11);
            Y = randn(s,64,1) + 1j*randn(s,64,1);  H = randn(s,64,1) + 1j*randn(s,64,1);
            [Xz, cz] = equalize_symbol(Y, H, 0.2, 0.5, 'zf');
            [Xm, cm] = equalize_symbol(Y, H, 0.2, 0.5, 'mmse');
            t.verifyEqual(Xm.*cm, Xz.*cz, 'AbsTol', 1e-12);
            t.verifyTrue(all(abs(Xm) < abs(Xz)));
        end
        function testKnownChannelReference(t)
            % Without noise the LTF estimate must equal the true response.
            for mode = {'none','static'}
                ch = default_config().ch;  ch.fading = mode{1};  ch.snrdB = Inf;  ch.cfoHz = 0;
                [r, truth] = apply_channel(tx_packet(uint8((1:100).'), [1 0 1 1 1 0 1]), ch, 1);
                H = channel_estimate(r, truth.packetStart + 192 - 3);
                t.verifyEqual(known_channel(truth, 3), H, 'AbsTol', 1e-12);
            end
        end
        function testQuantizer(t)
            t.verifyEqual(fx_q(2, [8 7]), 127/128);
            t.verifyEqual(fx_q(-2, [8 7]), -1);
            t.verifyEqual(fx_q(0.3, [8 7]), 38/128);
        end
    end
end

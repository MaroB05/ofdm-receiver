classdef tChannel < matlab.unittest.TestCase
    properties (TestParameter)
        pad = {0, 1, 57};
        cfo = {50e3, -50e3, 625e3};
        snr = {0, 10, 25};
    end
    properties
        x
    end
    methods (TestClassSetup)
        function makePacket(t)
            t.x = tx_packet(uint8(mod(0:999,251)'), [1 0 1 1 1 0 1]);
        end
    end
    methods (Static)
        function ch = off()
            ch = default_config().ch;
            ch.fading = 'none'; ch.cfoHz = 0; ch.snrdB = Inf;
        end
    end
    methods (Test)
        function testAllOff(t)
            [rx, truth] = apply_channel(t.x, t.off(), 1);
            t.verifyEqual(rx, [zeros(100,1); t.x; zeros(100,1)]);
            t.verifyEqual(truth.packetStart, 101);
            t.verifyEqual(truth.noiseVar, 0);
        end
        function testTiming(t, pad)
            ch = t.off(); ch.padBefore = pad;
            [rx, truth] = apply_channel(t.x, ch, 1);
            t.verifyEqual(rx(truth.packetStart + (0:9)'), t.x(1:10));
            t.verifyEqual(truth.packetStart, pad + 1);
        end
        function testCfo(t, cfo)
            ch = t.off(); ch.cfoHz = cfo;
            [rx, truth] = apply_channel(t.x, ch, 1);
            clean = [zeros(100,1); t.x; zeros(100,1)];
            n = (0:numel(clean)-1)';
            t.verifyEqual(rx, clean.*exp(1j*2*pi*cfo*n/20e6), 'AbsTol', 1e-9);
            t.verifyEqual(truth.cfoHz, cfo);
        end
        function testSnr(t, snr)
            ch = t.off(); clean = apply_channel(t.x, ch, 1);
            ch.snrdB = snr; Ps = mean(abs(t.x).^2); got = zeros(10,1);
            for k = 1:10
                [rx, truth] = apply_channel(t.x, ch, k);
                got(k) = 10*log10(Ps/mean(abs(rx-clean).^2));
            end
            t.verifyEqual(mean(got), snr, 'AbsTol', 0.1);
            t.verifyEqual(truth.noiseVar, Ps/10^(snr/10), 'RelTol', 1e-9);
        end
        function testSnrIgnoresFading(t)
            ch = t.off(); ch.snrdB = 10;
            [~, a] = apply_channel(t.x, ch, 1);
            ch.fading = 'tgn';
            [~, b] = apply_channel(t.x, ch, 1);
            t.verifyEqual(a.noiseVar, b.noiseVar);
        end
        function testRepeatable(t)
            ch = default_config().ch;
            t.verifyEqual(apply_channel(t.x,ch,3), apply_channel(t.x,ch,3));
        end
        function testNewFadingPerPacket(t)
            ch = default_config().ch;
            [~, a] = apply_channel(t.x, ch, 1);
            [~, b] = apply_channel(t.x, ch, 2);
            t.verifyNotEqual(a.pathGains, b.pathGains);
        end
        function testNoiseFadingIndependent(t)
            ch = default_config().ch;
            [~, a] = apply_channel(t.x, ch, 1);
            ch.snrdB = 5;
            [~, b] = apply_channel(t.x, ch, 1);
            t.verifyEqual(a.pathGains, b.pathGains);
        end
        function testGlobalStreamUntouched(t)
            before = rng;
            apply_channel(t.x, default_config().ch, 1);
            t.verifyEqual(rng, before);
        end
        function testNoNoiseWithFading(t)
            ch = t.off(); ch.fading = 'tgn';
            [rx, truth] = apply_channel(t.x, ch, 1);
            t.verifyTrue(all(isfinite(rx)));
            t.verifyEqual(truth.noiseVar, 0);
        end
        function testCombinedStart(t)
            [~, truth] = apply_channel(t.x, default_config().ch, 1);
            t.verifyEqual(truth.packetStart, 108);
        end
        function testInvalidSettingsRejected(t)
            % Without this check, a NaN SNR silently turns the noise off.
            ch = t.off(); ch.snrdB = NaN;
            t.verifyError(@() apply_channel(t.x, ch, 1), 'ofdm:config:snrdB');
            ch = t.off(); ch.padBefore = -1;
            t.verifyError(@() apply_channel(t.x, ch, 1), 'ofdm:config:padBefore');
        end
        function testTruthRebuildsChannel(t)
            ch = t.off();
            [~, truth] = apply_channel(t.x, ch, 1);
            t.verifyEqual(truth.filterCoefficients, 1);
            ch.fading = 'tgn';
            [rx, truth] = apply_channel(t.x, ch, 1);
            padded = [zeros(100,1); t.x; zeros(100,1)];
            padded(end+1:numel(rx)) = 0;
            want = zeros(size(rx));
            for p = 1:size(truth.pathGains,2)
                want = want + truth.pathGains(:,p).*filter(truth.filterCoefficients(p,:),1,padded);
            end
            t.verifyEqual(rx, want, 'AbsTol', 1e-12);
        end
        function testStaticAndCustomModes(t)
            ch = t.off(); ch.fading = 'static';
            rx = apply_channel(t.x, ch, 1);
            t.verifyEqual(rx, conv([zeros(100,1); t.x; zeros(100,1)], [1 0 0 .5 0 0 0 .25]'), 'AbsTol', 1e-12);
            ch.fading = 'custom';
            ch.custom = struct('delays',[0 1e-7],'gainsdB',[0 -3],'dopplerHz',0,'kFactor',3);
            [~, truth] = apply_channel(t.x, ch, 1);
            t.verifyEqual(size(truth.pathGains,2), 2);
        end
    end
end

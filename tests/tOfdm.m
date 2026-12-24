classdef tOfdm < matlab.unittest.TestCase
    methods (Test)
        function testPolarity(t)
            t.verifyEqual(pilot_polarity(0:7), [1 1 1 1 -1 -1 -1 1]);
            t.verifyEqual(pilot_polarity(127), pilot_polarity(0));
        end
        function testCarriers(t)
            s = RandStream('mt19937ar','Seed',3);
            syms = randn(s,48,2) + 1j*randn(s,48,2);
            x = reshape(ofdm_modulate(syms, [0 4]), 80, 2);
            X = fft(x(17:80,:));
            k = setdiff(-26:26, [-21 -7 0 7 21]);
            t.verifyEqual(X(mod(k,64)+1,:), syms, 'AbsTol', 1e-12);
            t.verifyEqual(X(mod([-21 -7 7 21],64)+1,:), [1;1;1;-1]*[1 -1], 'AbsTol', 1e-12);
            t.verifyLessThan(abs(X([1 28:38],:)), 1e-12);
        end
        function testCyclicPrefix(t)
            x = ofdm_modulate(map_symbols(zeros(48,1),1), 0);
            t.verifySize(x, [80 1]);
            t.verifyEqual(x(1:16), x(65:80));
        end
        function testStfAnnexG(t)
            x = build_preamble();
            want = [0.046+0.046j; -0.132+0.002j; -0.013-0.079j; 0.143-0.013j];   % Table G.3
            t.verifyLessThan(abs(real(x(1:4)-want)), 6e-4);
            t.verifyLessThan(abs(imag(x(1:4)-want)), 6e-4);
        end
        function testStfPeriodic(t)
            x = build_preamble();
            t.verifyEqual(x(1:144), x(17:160), 'AbsTol', 1e-12);
        end
        function testLtfAnnexG(t)
            x = build_preamble();
            want = [0.156; -0.005-0.120j; 0.040-0.111j; 0.097+0.083j];           % Table G.6
            t.verifyLessThan(abs(real(x(193:196)-want)), 6e-4);
            t.verifyLessThan(abs(imag(x(193:196)-want)), 6e-4);
        end
        function testLtfStructure(t)
            [x, ref] = build_preamble();
            t.verifySize(x, [320 1]);
            t.verifyEqual(x(193:256), x(257:320));
            t.verifyEqual(x(161:192), x(225:256));
            t.verifyEqual(ref.ltfTime, x(193:256));
            t.verifyEqual(fft(ref.ltfTime), ref.ltfFreq, 'AbsTol', 1e-12);
        end
    end
end

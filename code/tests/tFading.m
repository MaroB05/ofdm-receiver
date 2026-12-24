classdef tFading < matlab.unittest.TestCase
    properties (TestParameter)
        statistical = struct( ...
            'tgn',    @(x,seed) fade_tgn(x, struct('model','Model-B','speedKmh',1.2,'distanceM',10), seed), ...
            'custom', @(x,seed) fade_custom(x, struct('delays',[0 1.03e-7],'gainsdB',[0 -3], ...
                                                      'dopplerHz',50,'kFactor',[]), seed));
        model = {'Model-A','Model-B','Model-C','Model-D','Model-E','Model-F'};
    end
    methods (Static)
        function x = signal()
            s = RandStream('mt19937ar','Seed',4);
            x = randn(s,500,1) + 1j*randn(s,500,1);
        end
    end
    methods (Test)
        function testStaticIsConvolution(t)
            x = t.signal();
            [y, fade] = fade_static(x, struct('delays',[0 3 7],'gains',[1 0.5j 0.25]));
            h = [1 0 0 0.5j 0 0 0 0.25].';
            t.verifyEqual(y, conv(x,h), 'AbsTol', 1e-12);
            t.verifyEqual(fade.filterDelay, 0);
            t.verifyEqual(fade.pathDelays, [0 3 7]/20e6, 'AbsTol', 1e-15);
            t.verifyEqual(fade.pathGains, [1 0.5j 0.25]);
        end
        function testStaticSingleTap(t)
            x = t.signal();
            t.verifyEqual(fade_static(x, struct('delays',0,'gains',1)), x);
        end
        function testReconstruct(t, statistical)
            x = t.signal();
            [y, fade] = statistical(x, 5);
            F = fade.filterCoefficients;
            t.verifySize(y, [numel(x)+size(F,2)-1, 1]);
            padded = [x; zeros(size(F,2)-1,1)];
            want = zeros(size(y));
            for p = 1:size(F,1)
                want = want + fade.pathGains(:,p).*filter(F(p,:),1,padded);
            end
            t.verifyEqual(y, want, 'AbsTol', 1e-12);
        end
        function testFilterDelay(t, model)
            [y, fade] = fade_tgn(t.signal(), struct('model',model,'speedKmh',1.2,'distanceM',10), 1);
            t.verifyEqual(fade.filterDelay, 7*~strcmp(model,'Model-A'));
            t.verifyTrue(all(isfinite(y)));
        end
        function testSeed(t, statistical)
            x = t.signal();
            t.verifyEqual(statistical(x,5), statistical(x,5));
            t.verifyNotEqual(statistical(x,5), statistical(x,6));
        end
        function testUnitGain(t)
            cfg = struct('model','Model-B','speedKmh',1.2,'distanceM',10);
            p = zeros(300,1);
            for k = 1:300
                y = fade_tgn(ones(200,1), cfg, k);
                p(k) = mean(abs(y(30:190)).^2);
            end
            t.verifyGreaterThan(mean(p), 0.8);
            t.verifyLessThan(mean(p), 1.2);
        end
        function testRician(t)
            [~, fade] = fade_custom(ones(100,1), ...
                struct('delays',0,'gainsdB',0,'dopplerHz',0,'kFactor',1e6), 1);
            t.verifyEqual(abs(fade.pathGains), ones(size(fade.pathGains)), 'AbsTol', 0.01);
        end
    end
end

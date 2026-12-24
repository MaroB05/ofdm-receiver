classdef tConfig < matlab.unittest.TestCase
    properties (TestParameter)
        invalid = struct( ...
            'payloadZero',   {{'tx','payloadBytes',0,'payloadBytes','none'}}, ...
            'payloadBig',    {{'tx','payloadBytes',4092,'payloadBytes','none'}}, ...
            'payloadFrac',   {{'tx','payloadBytes',10.5,'payloadBytes','none'}}, ...
            'seedZero',      {{'tx','scramblerSeed',zeros(1,7),'scramblerSeed','none'}}, ...
            'seedShort',     {{'tx','scramblerSeed',[1 0 1],'scramblerSeed','none'}}, ...
            'fadingName',    {{'ch','fading','rain','fading','rain'}}, ...
            'staticFrac',    {{'ch','static',struct('delays',[0 1.5],'gains',[1 1]),'static','static'}}, ...
            'staticLength',  {{'ch','static',struct('delays',[0 1],'gains',1),'static','static'}}, ...
            'tgnModel',      {{'ch','tgn',struct('model','Model-Z','speedKmh',1.2,'distanceM',10),'tgn','tgn'}}, ...
            'customEmpty',   {{'ch','custom',struct('delays',[],'gainsdB',[],'dopplerHz',0,'kFactor',[]),'custom','custom'}}, ...
            'customUnits',   {{'ch','custom',struct('delays',[0 3 7],'gainsdB',[0 0 0],'dopplerHz',0,'kFactor',[]),'custom','custom'}}, ...
            'padNegative',   {{'ch','padBefore',-1,'padBefore','none'}}, ...
            'snrNaN',        {{'ch','snrdB',NaN,'snrdB','none'}});
        limit = {1, 4091};
    end
    methods (Test)
        function testDefaultInputFileFoundFromAnyFolder(t)
            t.applyFixture(matlab.unittest.fixtures.WorkingFolderFixture);
            cfg = default_config();
            t.verifyTrue(isfile(cfg.tx.inputFile));
        end
        function testDefaults(t)
            cfg = default_config();
            validate_config(cfg);
            t.verifyEqual(cfg.tx.payloadBytes, 1000);
            t.verifyEqual(cfg.ch.fading, 'tgn');
            t.verifyEqual(cfg.ch.tgn.model, 'Model-D');
        end
        function testInvalid(t, invalid)
            cfg = default_config();
            cfg.ch.fading = invalid{5};
            cfg.(invalid{1}).(invalid{2}) = invalid{3};
            t.verifyError(@() validate_config(cfg), ['ofdm:config:' invalid{4}]);
        end
        function testLimits(t, limit)
            cfg = default_config();
            cfg.tx.payloadBytes = limit;
            t.verifyWarningFree(@() validate_config(cfg));
        end
    end
end

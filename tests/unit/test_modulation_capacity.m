function tests=test_modulation_capacity
% Tests for modulationCapacity. Hand values use the frozen Week13 table.
    tests=functiontests(localfunctions);
end

function t=table13()
    root=fileparts(fileparts(fileparts(mfilename('fullpath'))));
    c=jsondecode(fileread(fullfile(root,'config','week13_interaction_design.json')));
    m=c.video.modulation;
    t=struct('sensitivity_dBm',m.sensitivity_dBm(:),'phyRate_bps',m.phyRate_bps(:), ...
        'sensitivityOffset_dB',m.sensitivityOffset_dB,'macEfficiency',m.macEfficiency);
end

function testHandSteps(tc)
    % thresholds = datasheet - 3 dB: BPSK -99, ..., 256QAM 3/4 -72 dBm.
    t=table13();
    % -83 dBm meets 64QAM 2/3 (threshold -86) but not 64QAM 3/4 (-80).
    o=modulationCapacity([-100;-99;-83;-80;-72;-50],t);
    verifyEqual(tc,o.modulationIndex,[0;1;6;7;9;9]);
    % 64QAM 2/3: 52 x 0.6 = 31.2; 64QAM 3/4: 58.5 x 0.6 = 35.1; top 78 x 0.6 = 46.8 Mbit/s
    verifyEqual(tc,o.capacity_bps,[0;3.9e6;31.2e6;35.1e6;46.8e6;46.8e6],'AbsTol',1e-3);
    verifyEqual(tc,o.margin_dB,[-1;0;3;0;0;22],'AbsTol',1e-12);
end

function testMonotoneAndNaN(tc)
    t=table13(); p=(-110:0.25:-40)';
    o=modulationCapacity(p,t);
    verifyTrue(tc,all(diff(o.capacity_bps)>=0));
    q=modulationCapacity([NaN;-60],t);
    verifyTrue(tc,isnan(q.capacity_bps(1)) && isnan(q.modulationIndex(1)));
end

function testInvalid(tc)
    t=table13();
    verifyError(tc,@()modulationCapacity(-60,setfield(t,'macEfficiency',0)),'week13:InvalidInput'); %#ok<SFLD>
    verifyError(tc,@()modulationCapacity([-60 -50],t),'week13:InvalidInput');
    verifyError(tc,@()modulationCapacity(Inf,t),'week13:InvalidInput');
    bad=t; bad.sensitivity_dBm=flipud(bad.sensitivity_dBm);
    verifyError(tc,@()modulationCapacity(-60,bad),'week13:InvalidInput');
end

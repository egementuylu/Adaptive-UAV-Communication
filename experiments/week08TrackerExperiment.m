function [scalar,rows]=week08TrackerExperiment()
%WEEK08TRACKEREXPERIMENT Frozen W8 scalar/integrated design; all inputs ASSUMED.
    hand=[0 1 2 3 5 4 3 1 -1 -4 -4];
    inputs={hand,-hand,[0 1 1 3 3],[0 .25 .5 .25 0 -.5],[0 100 -100 100],hand};
    ids=["hand","mirror","repeat","fractional","large","zero"];
    widths=[2 2 2 .25 .25 0]; initial=[0 0 0 .25 0 0];
    scalar=table();
    for i=1:numel(inputs)
        x=inputs{i}; s=initializeScalarPlay(x(1),initial(i),widths(i));
        for k=1:numel(x)
            prev=s.output_deg; s=advanceScalarPlay(s,x(k));
            row=table(ids(i),k,x(k),prev,s.output_deg,widths(i), ...
                'VariableNames',{'sequenceID','step','motor_deg','previousOutput_deg','output_deg','halfWidth_deg'});
            scalar=[scalar;row]; %#ok<AGROW>
        end
    end
    cases=["wrap_reversal","tilt_stops","keyhole","fractional_arrival"];
    az=[350 370 390 360 340 380;350 355 360 365 350 340; ...
        350 370 550 530 370 350;350 355 330 375 345 365];
    el=[10 20 30 10 -10 20;10 90 -90 90 -90 0; ...
        10 86 90 86 30 10;10 12 8 25 -5 15];
    modes=["ideal","delayed","play"]; links=["telemetry","video"];
    t=(0:0.1:8)'; commandTime=[0;1;2;3;4;6]; n=numel(t); rows=table();
    [tele,video]=linkSpecs();
    for c=1:4
        losAz=interp1(commandTime,az(c,:)',min(t,6));
        losEl=interp1(commandTime,el(c,:)',min(t,6));
        for m=1:3
            s=struct('mode','SLEW','initialPan_deg',350,'initialTilt_deg',10, ...
                'panRate_deg_s',20,'tiltRate_deg_s',15,'tiltMin_deg',-80,'tiltMax_deg',80, ...
                'commandLatency_s',0.25,'keyholeElevation_deg',85, ...
                'commandTime_s',commandTime,'commandAz_deg',az(c,:)', 'commandEl_deg',el(c,:)');
            if m==1, s.mode='IDEAL'; end
            if m==3
                s.backlash=struct('panHalfWidth_deg',2,'tiltHalfWidth_deg',1, ...
                    'initialOutputPanUnwrapped_deg',350,'initialOutputTilt_deg',10);
            end
            o=simulateCommonTrackerLinks(t,losAz,losEl,1000+0*t,s,tele,video);
            motorPan=NaN(n,1); motorTilt=motorPan; outputPan=motorPan;
            if m==3
                motorPan=o.motorPanUnwrapped_deg; motorTilt=o.motorTilt_deg;
                outputPan=o.outputPanUnwrapped_deg;
            end
            poseError=zeros(n,1);
            for k=1:n
                u=direction(losAz(k),losEl(k)); v=direction(o.pan_deg(k),o.tilt_deg(k));
                poseError(k)=atan2d(norm(cross(u,v)),dot(u,v));
            end
            for l=1:2
                q=o.(char(links(l)));
                row=table(repmat(cases(c),n,1),repmat(modes(m),n,1),repmat(links(l),n,1), ...
                    t,losAz,losEl,1000+0*t,o.pan_deg,o.tilt_deg,motorPan,motorTilt,outputPan, ...
                    o.commandAge_s,poseError,q.gain_dBi,q.attenuation_dB,q.pathLoss_dB,q.rxPower_dBm, ...
                    'VariableNames',{'caseID','mode','link','time_s','losAz_deg','losEl_deg','range_m', ...
                    'pan_deg','tilt_deg','motorPanUnwrapped_deg','motorTilt_deg','outputPanUnwrapped_deg', ...
                    'commandAge_s','poseError_deg','gain_dBi','attenuation_dB','pathLoss_dB','rxPower_dBm'});
                rows=[rows;row]; %#ok<AGROW>
            end
        end
    end
end
function u=direction(a,e)
    u=[sind(a)*cosd(e);cosd(a)*cosd(e);sind(e)];
end
function [tele,video]=linkSpecs()
    p=struct('peakGain_dBi',10,'beamwidthAz_deg',30,'beamwidthEl_deg',30, ...
        'maxAtten_dB',30,'azOffset_deg',0,'elOffset_deg',0);
    rf=struct('frequency_Hz',900e6,'txPower_dBm',20,'txFeedLoss_dB',0, ...
        'txGain_dBi',0,'rxFeedLoss_dB',0,'otherLoss_dB',0);
    tele=struct('pattern',p,'rf',rf); p.peakGain_dBi=12; p.beamwidthAz_deg=20;
    p.beamwidthEl_deg=20; p.azOffset_deg=5; rf.frequency_Hz=5.735e9;
    video=struct('pattern',p,'rf',rf);
end

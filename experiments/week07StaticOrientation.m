function rows=week07StaticOrientation()
%WEEK07STATICORIENTATION W7-STATIC-ORIENTATION-V1, ASSUMED inputs only.
% One shared mechanical pose, two independent scalar gain evaluations.
    poses=zeros(47,4); k=0;
    for pan=[0 90 359]
        for tilt=[0 60 85]
            for delta=[-30 -15 0 15 30]
                k=k+1; poses(k,:)=[pan tilt pan+delta tilt];
            end
        end
    end
    poses(46,:)=[0 90 NaN 90]; poses(47,:)=[0 -90 NaN -90];
    patterns={struct('peakGain_dBi',10,'beamwidthAz_deg',30, ...
        'beamwidthEl_deg',30,'maxAtten_dB',30,'azOffset_deg',0,'elOffset_deg',0), ...
        struct('peakGain_dBi',12,'beamwidthAz_deg',20, ...
        'beamwidthEl_deg',20,'maxAtten_dB',30,'azOffset_deg',5,'elOffset_deg',0)};
    names=["telemetry" "video"]; data=zeros(94,10); links=strings(94,1);
    for p=1:47
        for l=1:2
            i=2*(p-1)+l; q=poses(p,:);
            [g,a,az,el,sep]=assumedDirectionalGain(q(1),q(2),q(3),q(4),patterns{l});
            data(i,:)=[p q g a az el sep]; links(i)=names(l);
        end
    end
    rows=array2table(data,'VariableNames',{'poseID','pan_deg','tilt_deg', ...
        'losAz_deg','losEl_deg','gain_dBi','attenuation_dB', ...
        'localAz_deg','localEl_deg','separation_deg'});
    rows.link=links;
end

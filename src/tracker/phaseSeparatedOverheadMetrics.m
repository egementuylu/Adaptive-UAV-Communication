function phases = phaseSeparatedOverheadMetrics(los, sim, ...
    telemetrySpec, videoSpec, phaseSpec)
%PHASESEPARATEDOVERHEADMETRICS Split acquisition/approach/overhead/exit.
% This is a diagnostic on unapproved synthetic pan-hold, NOT a policy
% ranking or evidence that an actual physical mount can perform motion.
% All required phase boundaries and antenna cap parameters explicit.
% A zero-length phase is rejected, never hidden as a NaN average.
%
% phaseSpec.acquisitionEnd_s = end initial target acquisition
% phaseSpec.overheadHalfWidth_s = symmetric half-width about crossing
% phase partition: [t0,acqEnd),[acqEnd,cross-half),
%                  [cross-half,cross+half),[cross+half,tEnd).
    arguments
        los (1,1) struct
        sim (1,1) struct
        telemetrySpec (1,1) struct
        videoSpec (1,1) struct
        phaseSpec (1,1) struct
    end
    needed={'acquisitionEnd_s','overheadHalfWidth_s', ...
        'penaltyThreshold_dB'};
    for k=1:numel(needed)
        field=needed{k};
        if ~isfield(phaseSpec,field)
            error('metrics:MissingPhaseField','Missing %s',field);
        end
        validateattributes(phaseSpec.(field),{'double'}, ...
            {'scalar','real','finite'},mfilename,field);
    end
    t=los.time_s;
    if numel(t)<2 || ~isequal(sim.time_s,t) || ...
            ~isfield(los,'crossingTime_s') || ~all(sim.geometryValid)
        error('metrics:InvalidSeries','Missing geometry or time alignment.');
    end
    x=los.crossingTime_s;
    half=phaseSpec.overheadHalfWidth_s;
    edges=[t(1),phaseSpec.acquisitionEnd_s,x-half,x+half,t(end)];
    if phaseSpec.penaltyThreshold_dB<0 || any(diff(edges)<=0)
        error('metrics:InvalidPhases','All four phases must have positive duration.');
    end
    labels={'acquisition','approach','overhead','exit'};
    phases=struct();
    for k=1:4
        name=labels{k};
        phases.(name)=struct('start_s',edges(k),'end_s',edges(k+1), ...
            'telemetry',linkPhase(t,los,sim,telemetrySpec, ...
                sim.telemetry.attenuation_dB,edges(k),edges(k+1), ...
                phaseSpec.penaltyThreshold_dB), ...
            'video',linkPhase(t,los,sim,videoSpec, ...
                sim.video.attenuation_dB,edges(k),edges(k+1), ...
                phaseSpec.penaltyThreshold_dB));
    end
    phases.policyApproved=false;
    phases.provenance='ASSUMED_SYNTHETIC';
    phases.phaseBoundaries_s=edges;
    phases.metricsAreIndependentOfActuatorSafety=true;
end

function s=linkPhase(t,los,sim,link,atten,startTime,endTime,threshold)
    sep=NaN(numel(t),1);
    for n=1:numel(t)
        [~,~,~,~,sep(n)]=assumedDirectionalGain( ...
            sim.pan_deg(n),sim.tilt_deg(n), ...
            los.azimuth_deg(n),los.elevation_deg(n),link.pattern);
    end
    s=timeWindowPenaltyStats(t,atten,sep,startTime,endTime, ...
        link.pattern.maxAtten_dB,threshold);
end

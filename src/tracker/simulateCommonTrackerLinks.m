function out = simulateCommonTrackerLinks(t_s,losAz_deg,losEl_deg, ...
    range_m,trackerSpec,telemetrySpec,videoSpec)
%SIMULATECOMMONTRACKERLINKS Event-driven synthetic common-mount RF model.
% t_s [s], losAz_deg, losEl_deg [deg], range_m [m]: Nx1 output grid.
% All are explicit COLUMN double vectors and time strictly increases.
% Optionally, supply a separate command stream in trackerSpec:
%   commandTime_s, commandAz_deg, commandEl_deg (all Mx1 doubles).
% If omitted, the output grid LOS samples also serve as input commands.
% Command arrivals are timestamped by commandTime_s + commandLatency_s.
%
% SLEW integrates independently on [previous_output_time,current_time],
% splitting intervals at arrival instants. It does not accidentally add
% one grid step to transport latency. Commands at an output timestamp
% become eligible on that timestamp; finite-rate actuators do not move
% in zero time, ideal infinite-rate test actuators may snap immediately.
% Actual sample-and-hold command age is distinct from configured latency.
%
% KEYHOLE: if abs(el) >= keyholeElevation_deg, maintain current PAN
% rather than tracking numerically ill-conditioned azimuth; tilt follows
% elevation. Exactly vertical LOS (azimuth NaN, elevation +/-90deg) is
% valid if range is finite and positive. The gain model uses 3D vectors
% and therefore has no fake azimuth discontinuity at zenith.
%
% Output: Nx1 pan_deg, tilt_deg, geometryValid, keyholeActive,
% commandAge_s, and separate telemetry/video power and loss arrays.
% The model is ASSUMED / SYNTHETIC. No measured RF calibration or
% real pan hard stop, cable wrap, acceleration or motor faults.
% Optional explicit trackerSpec.backlash adds ASSUMED scalar play after
% motor rate/tilt limits; see WEEK08_INTEGRATED_DESIGN.md. No hardware model.
    arguments
        t_s double {mustBeReal}
        losAz_deg double {mustBeReal}
        losEl_deg double {mustBeReal}
        range_m double {mustBeReal}
        trackerSpec (1,1) struct
        telemetrySpec (1,1) struct
        videoSpec (1,1) struct
    end
    n=numel(t_s);
    if n==0 || ~iscolumn(t_s) || ~iscolumn(losAz_deg) || ...
            ~iscolumn(losEl_deg) || ~iscolumn(range_m) || ...
            numel(losAz_deg)~=n || numel(losEl_deg)~=n || ...
            numel(range_m)~=n
        error('tracker:InvalidSeries','LOS outputs must be equal-length Nx1 columns.');
    end
    if any(~isfinite(t_s)) || any(t_s<0) || any(diff(t_s)<=0)
        error('tracker:InvalidTime','Output time must increase and be nonnegative.');
    end
    validateTrackerSpec(trackerSpec);
    validateLinkSpec(telemetrySpec);
    validateLinkSpec(videoSpec);
    mode=upper(string(trackerSpec.mode));
    if ~isscalar(mode) || ~any(mode==["SLEW","IDEAL"])
        error('tracker:InvalidMode','Tracker mode must be SLEW or IDEAL.');
    end

    valid=isValidLos(losAz_deg,losEl_deg) & ...
        isfinite(range_m) & range_m>0;
    keyhole=valid & abs(losEl_deg)>=trackerSpec.keyholeElevation_deg;
    pose=struct('pan_deg',mod(trackerSpec.initialPan_deg,360), ...
        'tilt_deg',trackerSpec.initialTilt_deg);
    play=initializePlay(trackerSpec,mode);
    motorPan=NaN(n,1); motorTilt=NaN(n,1); outputPan=NaN(n,1);
    pan=NaN(n,1);
    tilt=NaN(n,1);
    age=NaN(n,1);
    tele=emptyLink(n,isfield(telemetrySpec.rf,'receiverThreshold_dBm'));
    vid=emptyLink(n,isfield(videoSpec.rf,'receiverThreshold_dBm'));

    [commandTime,commandAz,commandEl]=commandSeries( ...
        trackerSpec,t_s,losAz_deg,losEl_deg,valid);
    m=numel(commandTime);
    commandValid=isValidLos(commandAz,commandEl);
    arrival=commandTime+trackerSpec.commandLatency_s;
    if any(~isfinite(arrival))
        error('tracker:InvalidLatency','Arrival time must be finite.');
    end
    nextEvent=1;
    activeCommand=0;
    currentTime=t_s(1);
    for k=1:n
        if mode=="IDEAL"
            if valid(k)
                if ~keyhole(k)
                    pose.pan_deg=mod(losAz_deg(k),360);
                end
                pose.tilt_deg=clampTilt(losEl_deg(k),trackerSpec);
                age(k)=0;
            end
        else
            stopTime=t_s(k);
            % Process all command arrivals through each output timestamp,
            % independent of the integration output time step.
            while nextEvent<=m && arrival(nextEvent)<=stopTime
                eventTime=max(currentTime,arrival(nextEvent));
                [pose,play]=moveWithActive(pose,play,activeCommand,commandAz, ...
                    commandEl,trackerSpec,eventTime-currentTime);
                currentTime=eventTime;
                if commandValid(nextEvent)
                    activeCommand=nextEvent;
                end
                % +Inf rates are a limiting-case analytical actuator.
                % With latency=0 and command times=output times, this
                % makes SLEW reproduce the instantaneous IDEAL baseline.
                if activeCommand>0
                    [pose,play]=moveWithActive(pose,play,activeCommand,commandAz, ...
                        commandEl,trackerSpec,0);
                end
                nextEvent=nextEvent+1;
            end
            [pose,play]=moveWithActive(pose,play,activeCommand,commandAz, ...
                commandEl,trackerSpec,stopTime-currentTime);
            currentTime=stopTime;
            if activeCommand>0
                age(k)=t_s(k)-commandTime(activeCommand);
            end
        end
        outputPose=pose;
        if ~isempty(play)
            motorPan(k)=play.pan.motor_deg; motorTilt(k)=play.tilt.motor_deg;
            outputPan(k)=play.pan.output_deg;
            outputPose=struct('pan_deg',mod(play.pan.output_deg,360), ...
                'tilt_deg',play.tilt.output_deg);
        end
        pan(k)=outputPose.pan_deg;
        tilt(k)=outputPose.tilt_deg;
        if valid(k)
            tele=populateLink(tele,k,outputPose, ...
                losAz_deg(k),losEl_deg(k),range_m(k),telemetrySpec);
            vid=populateLink(vid,k,outputPose, ...
                losAz_deg(k),losEl_deg(k),range_m(k),videoSpec);
        end
    end
    out=struct('model','SYNTHETIC_COMMON_TRACKER_TWO_LINK', ...
        'scenario',char(mode),'time_s',t_s, ...
        'geometryValid',valid,'keyholeActive',keyhole, ...
        'pan_deg',pan,'tilt_deg',tilt,'commandAge_s',age, ...
        'telemetry',tele,'video',vid);
    if ~isempty(play)
        out.motorPanUnwrapped_deg=motorPan; out.motorTilt_deg=motorTilt;
        out.outputPanUnwrapped_deg=outputPan;
    end
end

function v=isValidLos(az,el)
    v=isfinite(el) & abs(el)<=90 & ...
        (isfinite(az) | (isnan(az) & abs(el)==90));
end

function [t,az,el]=commandSeries(spec,tOutput,azOutput,elOutput,valid)
    keys={'commandTime_s','commandAz_deg','commandEl_deg'};
    present=cellfun(@(key)isfield(spec,key),keys);
    if any(present) && ~all(present)
        error('tracker:IncompleteCommands', ...
            'Provide all commandTime_s/commandAz_deg/commandEl_deg fields.');
    end
    if all(present)
        t=spec.commandTime_s;
        az=spec.commandAz_deg;
        el=spec.commandEl_deg;
        if ~isa(t,'double') || ~isa(az,'double') || ~isa(el,'double') ...
                || ~iscolumn(t) || ~iscolumn(az) || ~iscolumn(el) ...
                || numel(t)~=numel(az) || numel(t)~=numel(el) ...
                || ~isreal(t) || ~isreal(az) || ~isreal(el) ...
                || any(~isfinite(t)) || any(t<0) || any(diff(t)<=0)
            error('tracker:InvalidCommands','Invalid independent command series.');
        end
    else
        t=tOutput;
        az=azOutput;
        el=elOutput;
        % A missing range does not create a valid command when the same
        % output/command data is used. Invalid rows are kept in time.
        az(~valid)=NaN;
        el(~valid)=NaN;
    end
end

function [pose,play]=moveWithActive(pose,play,idx,az,el,spec,dt)
    if idx<=0
        return
    end
    if abs(el(idx))>=spec.keyholeElevation_deg
        targetPan=pose.pan_deg; % keep pan during high-elevation passage
    else
        targetPan=az(idx);
    end
    target=struct('pan_deg',targetPan,'tilt_deg',el(idx));
    delta=mod(targetPan-pose.pan_deg+180,360)-180;
    if ~isinf(spec.panRate_deg_s)
        delta=sign(delta)*min(abs(delta),spec.panRate_deg_s*dt);
    end
    pose=advanceCommonTracker(pose,target,spec,dt);
    if ~isempty(play)
        play.pan=advanceScalarPlay(play.pan,play.pan.motor_deg+delta);
        play.tilt=advanceScalarPlay(play.tilt,pose.tilt_deg);
    end
end

function play=initializePlay(s,mode)
    play=[];
    if ~isfield(s,'backlash'), return; end
    b=s.backlash;
    keys={'panHalfWidth_deg','tiltHalfWidth_deg', ...
        'initialOutputPanUnwrapped_deg','initialOutputTilt_deg'};
    if mode~="SLEW" || ~isstruct(b) || ~isscalar(b) || ~all(isfield(b,keys))
        error('tracker:InvalidPlay','Explicit backlash fields require SLEW mode.');
    end
    play.pan=initializeScalarPlay(s.initialPan_deg, ...
        b.initialOutputPanUnwrapped_deg,b.panHalfWidth_deg);
    play.tilt=initializeScalarPlay(s.initialTilt_deg, ...
        b.initialOutputTilt_deg,b.tiltHalfWidth_deg);
    if b.initialOutputTilt_deg<s.tiltMin_deg || b.initialOutputTilt_deg>s.tiltMax_deg
        error('tracker:InvalidPlay','Initial output tilt outside limits.');
    end
end

function t=clampTilt(t,s)
    t=min(s.tiltMax_deg,max(s.tiltMin_deg,t));
end

function validateTrackerSpec(s)
    keys={'initialPan_deg','initialTilt_deg','tiltMin_deg', ...
        'tiltMax_deg','commandLatency_s','keyholeElevation_deg'};
    if ~isfield(s,'mode')
        error('tracker:MissingField','Tracker mode is required.');
    end
    for i=1:numel(keys)
        k=keys{i};
        if ~isfield(s,k)
            error('tracker:MissingField','Missing tracker field: %s',k);
        end
        validateattributes(s.(k),{'double'}, ...
            {'scalar','real','finite'},mfilename,k);
    end
    for k={'panRate_deg_s','tiltRate_deg_s'}
        name=k{1};
        if ~isfield(s,name)
            error('tracker:MissingField','Missing tracker rate: %s',name);
        end
        r=s.(name);
        if ~isa(r,'double') || ~isscalar(r) || ~isreal(r) || ...
                isnan(r) || r<=0
            error('tracker:InvalidRate','Rate must be >0 or +Inf.');
        end
    end
    if s.commandLatency_s<0 || s.keyholeElevation_deg<=0 || ...
        s.keyholeElevation_deg>=90 || ...
        s.tiltMin_deg>s.tiltMax_deg || ...
        s.tiltMin_deg< -90 || s.tiltMax_deg>90 || ...
        s.initialTilt_deg<s.tiltMin_deg || ...
        s.initialTilt_deg>s.tiltMax_deg
        error('tracker:InvalidSpec','Invalid limits/latency/keyhole threshold.');
    end
end

function validateLinkSpec(s)
    if ~isfield(s,'rf') || ~isfield(s,'pattern')
        error('tracker:InvalidLink','Each link needs rf and pattern structs.');
    end
    if isfield(s.rf,'rxGain_dBi') || isfield(s.rf,'distance_m')
        error('tracker:OverrideForbidden', ...
            'Receive gain and range are calculated internally.');
    end
    required={'frequency_Hz','txPower_dBm','txFeedLoss_dB', ...
        'txGain_dBi','rxFeedLoss_dB','otherLoss_dB'};
    for j=1:numel(required)
        if ~isfield(s.rf,required{j})
            error('tracker:MissingLinkField','Missing RF field: %s',required{j});
        end
    end
    assumedDirectionalGain(0,0,0,0,s.pattern);
    rf=s.rf;
    rf.rxGain_dBi=0;
    rf.distance_m=1;
    freeSpaceLinkBudget(rf);
end

function result=emptyLink(n,thresholdKnown)
    result=struct('gain_dBi',NaN(n,1), ...
        'attenuation_dB',NaN(n,1),'pathLoss_dB',NaN(n,1), ...
        'rxPower_dBm',NaN(n,1),'margin_dB',NaN(n,1), ...
        'marginAvailable',thresholdKnown);
end

function dst=populateLink(dst,k,pose,az,el,dist,link)
    [gain,atten]=assumedDirectionalGain(pose.pan_deg, ...
        pose.tilt_deg,az,el,link.pattern);
    rf=link.rf;
    rf.rxGain_dBi=gain;
    rf.distance_m=dist;
    b=freeSpaceLinkBudget(rf);
    dst.gain_dBi(k)=gain;
    dst.attenuation_dB(k)=atten;
    dst.pathLoss_dB(k)=b.pathLoss_dB;
    dst.rxPower_dBm(k)=b.rxPower_dBm;
    dst.margin_dB(k)=b.margin_dB;
end


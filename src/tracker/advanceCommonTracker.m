function next = advanceCommonTracker(state,target,spec,dt_s)
%ADVANCECOMMONTRACKER ASSUMED cyclic pan/tilt with rate limits [deg/s].
% Inf rate is a mathematical ideal actuator for limiting-case tests, NOT
% a real motor. Pan has NO cable-wrap or hard-stop model.
    arguments
        state (1,1) struct
        target (1,1) struct
        spec (1,1) struct
        dt_s (1,1) double {mustBeReal,mustBeFinite,mustBeNonnegative}
    end
    requireFinite(state,'pan_deg');
    requireFinite(state,'tilt_deg');
    requireFinite(target,'pan_deg');
    requireFinite(target,'tilt_deg');
    requireFinite(spec,'tiltMin_deg');
    requireFinite(spec,'tiltMax_deg');
    requirePositiveRate(spec,'panRate_deg_s');
    requirePositiveRate(spec,'tiltRate_deg_s');
    if spec.tiltMin_deg > spec.tiltMax_deg || ...
            spec.tiltMin_deg < -90 || spec.tiltMax_deg > 90
        error('tracker:InvalidLimits','Invalid tilt limits.');
    end
    if state.tilt_deg < spec.tiltMin_deg || state.tilt_deg > spec.tiltMax_deg
        error('tracker:StateOutsideLimits','Initial tilt exceeds limits.');
    end
    deltaPan = mod(target.pan_deg-state.pan_deg+180,360)-180;
    tiltDesired = min(spec.tiltMax_deg,max(spec.tiltMin_deg,target.tilt_deg));
    deltaTilt = tiltDesired - state.tilt_deg;
    if isinf(spec.panRate_deg_s)
        panStep = deltaPan;  % Instantaneous ideal actuator, even at dt=0
    else
        panStep = sign(deltaPan)*min(abs(deltaPan),spec.panRate_deg_s*dt_s);
    end
    if isinf(spec.tiltRate_deg_s)
        tiltStep = deltaTilt;
    else
        tiltStep = sign(deltaTilt)*min(abs(deltaTilt),spec.tiltRate_deg_s*dt_s);
    end
    next = struct('pan_deg',mod(state.pan_deg+panStep,360), ...
        'tilt_deg',state.tilt_deg+tiltStep);
end

function requireFinite(s,name)
    if ~isfield(s,name)
        error('tracker:MissingField','Missing field %s.',name);
    end
    validateattributes(s.(name),{'double'}, ...
        {'scalar','real','finite'},mfilename,name);
end

function requirePositiveRate(s,name)
    if ~isfield(s,name)
        error('tracker:MissingField','Missing field %s.',name);
    end
    x=s.(name);
    if ~isa(x,'double') || ~isscalar(x) || ~isreal(x) || ...
            isnan(x) || x<=0
        error('tracker:InvalidRate','%s must be positive finite or +Inf.',name);
    end
end

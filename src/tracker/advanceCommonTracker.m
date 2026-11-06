function next = advanceCommonTracker(state, target, spec, dt_s)
%ADVANCECOMMONTRACKER One discrete pan/tilt slew-limited sample.
% Inputs:
%   state.pan_deg [0,360), state.tilt_deg [deg]
%   target.pan_deg [deg], target.tilt_deg [deg]
%   spec.panRate_deg_s >0, spec.tiltRate_deg_s >0
%   spec.tiltMin_deg <= spec.tiltMax_deg [deg], within [-90,90].
%   dt_s >=0 [seconds]. Output is a struct with pan_deg, tilt_deg.
%
% MODEL ASSUMPTIONS (ASSUMED, not a hardware controller):
% - Pan is cyclic with NO cable-wrap/hard-stop restriction; this must NOT
%   be used as a physical actuator command without mechanical review.
% - Minimum angular pan route (ties at 180 degrees go negative).
% - Independent rate-limited pan and tilt axes; no acceleration/backlash.
% - Tilt target saturates to mechanical limits before rate limiting.
% - Transport/sample delay is modeled by simulateCommonTrackerLinks.m.
    arguments
        state (1,1) struct
        target (1,1) struct
        spec (1,1) struct
        dt_s (1,1) double {mustBeReal,mustBeFinite,mustBeNonnegative}
    end
    requireScalarField(state,'pan_deg');
    requireScalarField(state,'tilt_deg');
    requireScalarField(target,'pan_deg');
    requireScalarField(target,'tilt_deg');
    requireScalarField(spec,'panRate_deg_s');
    requireScalarField(spec,'tiltRate_deg_s');
    requireScalarField(spec,'tiltMin_deg');
    requireScalarField(spec,'tiltMax_deg');
    if spec.panRate_deg_s <= 0 || spec.tiltRate_deg_s <= 0
        error('tracker:InvalidRate','Slew rates must be strictly positive.');
    end
    if spec.tiltMin_deg > spec.tiltMax_deg || ...
            spec.tiltMin_deg < -90 || spec.tiltMax_deg > 90
        error('tracker:InvalidLimits','Invalid tilt mechanical limits.');
    end
    if state.tilt_deg < spec.tiltMin_deg || state.tilt_deg > spec.tiltMax_deg
        error('tracker:StateOutsideLimits','Initial tilt outside limits.');
    end

    deltaPan = mod(target.pan_deg-state.pan_deg+180,360)-180;
    panStep = sign(deltaPan)*min(abs(deltaPan),spec.panRate_deg_s*dt_s);
    boundedTilt = min(spec.tiltMax_deg,max(spec.tiltMin_deg,target.tilt_deg));
    deltaTilt = boundedTilt-state.tilt_deg;
    tiltStep = sign(deltaTilt)*min(abs(deltaTilt),spec.tiltRate_deg_s*dt_s);
    next = struct('pan_deg',mod(state.pan_deg+panStep,360), ...
        'tilt_deg',state.tilt_deg+tiltStep);
end

function requireScalarField(s,name)
    if ~isfield(s,name)
        error('tracker:MissingField','Required field missing: %s',name);
    end
    validateattributes(s.(name),{'double'}, ...
        {'scalar','real','finite'},mfilename,name);
end


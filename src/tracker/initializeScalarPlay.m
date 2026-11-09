function state=initializeScalarPlay(x_deg,y_deg,halfWidth_deg)
%INITIALIZESCALARPLAY Explicit initial state, ASSUMED noncyclic play [deg].
    for v={x_deg,y_deg,halfWidth_deg}
        if ~isa(v{1},'double') || ~isscalar(v{1}) || ~isreal(v{1}) || ~isfinite(v{1})
            error('tracker:InvalidPlay','Play inputs must be finite real double scalars.');
        end
    end
    if halfWidth_deg<0 || ~isfinite(x_deg-halfWidth_deg) || ...
            ~isfinite(x_deg+halfWidth_deg) || y_deg<x_deg-halfWidth_deg || ...
            y_deg>x_deg+halfWidth_deg
        error('tracker:InvalidPlay','Invalid width, numeric interval or initial separation.');
    end
    state=struct('motor_deg',x_deg,'output_deg',y_deg,'halfWidth_deg',halfWidth_deg);
end

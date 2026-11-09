function next=advanceScalarPlay(state,motor_deg)
%ADVANCESCALARPLAY Project persistent output onto [motor-b,motor+b] [deg].
% Scalar, noncyclic mathematical hysteresis; no motor dynamics/hardware claim.
    if ~isstruct(state) || ~isscalar(state) || ...
            ~all(isfield(state,{'motor_deg','output_deg','halfWidth_deg'}))
        error('tracker:InvalidPlay','Explicit initialized scalar state required.');
    end
    initializeScalarPlay(state.motor_deg,state.output_deg,state.halfWidth_deg);
    % Validate new motor/interval independently without resetting stored output.
    initializeScalarPlay(motor_deg,motor_deg,state.halfWidth_deg);
    b=state.halfWidth_deg;
    y=max(motor_deg-b,min(motor_deg+b,state.output_deg));
    next=initializeScalarPlay(motor_deg,y,b);
end

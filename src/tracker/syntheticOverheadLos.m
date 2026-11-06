function los = syntheticOverheadLos(t_s, vEast_m_s, missNorth_m, ...
    heightUp_m, crossingTime_s)
%SYNTHETICOVERHEADLOS Deterministic ideal ENU overflight experiment.
%  East(t) = velocity*(t-crossingTime), North = signed lateral miss,
%  Up = constant altitude above a level *local* ENU origin.
%  NOT WGS84 flight data, wind/terrain/ellipsoid, or measured navigation.
%  Every input parameter is ASSUMED; velocity must be positive.
%  Returns same-column scalar Week 2 ENU geometry at each sample.
%  At miss=0 and t=crossingTime, azimuth is NaN and elevation +90.
    arguments
        t_s (:,1) double {mustBeReal,mustBeFinite}
        vEast_m_s (1,1) double {mustBeReal,mustBeFinite,mustBePositive}
        missNorth_m (1,1) double {mustBeReal,mustBeFinite}
        heightUp_m (1,1) double {mustBeReal,mustBeFinite,mustBePositive}
        crossingTime_s (1,1) double {mustBeReal,mustBeFinite,mustBeNonnegative}
    end
    if isempty(t_s) || any(t_s<0) || any(diff(t_s)<=0) || ...
            t_s(1)>crossingTime_s || t_s(end)<crossingTime_s
        error('overhead:InvalidTimes', ...
            'Time must increase, be nonnegative, and cover crossing.');
    end
    n=numel(t_s);
    east=vEast_m_s*(t_s-crossingTime_s);
    north=missNorth_m*ones(n,1);
    up=heightUp_m*ones(n,1);
    az=NaN(n,1);el=NaN(n,1);
    horizontal=NaN(n,1);slant=NaN(n,1);
    for k=1:n
        [az(k),el(k),horizontal(k),slant(k)]= ...
            enuToAzEl(east(k),north(k),up(k));
    end
    los=struct('time_s',t_s,'east_m',east,'north_m',north, ...
        'up_m',up,'azimuth_deg',az,'elevation_deg',el, ...
        'horizontalRange_m',horizontal,'slantRange_m',slant, ...
        'synthetic',true,'provenance','ASSUMED_LOCAL_ENU_STRAIGHT_LINE', ...
        'crossingTime_s',crossingTime_s,'lateralMiss_m',missNorth_m, ...
        'speedEast_m_s',vEast_m_s,'heightUp_m',heightUp_m);
end


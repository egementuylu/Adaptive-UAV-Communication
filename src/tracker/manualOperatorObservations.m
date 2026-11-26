function M=manualOperatorObservations(track,op)
%MANUALOPERATOROBSERVATIONS What a human aiming the dish by hand knows (CP W14 003).
%
% Purpose
%   The old competition system had no tracker: an operator turned the
%   LiteBeam by hand (owner, 2026-11-25). This function builds the stream of
%   directions the operator acts on, in the same form as telemetry
%   observations (measurement time, arrival time, ENU point), so the frozen
%   Week09 "hold" estimator and the Week08 tracker can be reused unchanged.
%
% Theory (owner statements, USER_RECORDED 2026-11-25; values ASSUMED)
%   1. EYE: while the UAV is close enough to be seen (range <= visualRange_m)
%      the operator follows it by eye: each GPS fix time gives one
%      observation of the true position, acted on reactionLatency_s later.
%      Owner: lost from sight at about 500-800 m (small in the sky).
%   2. CALLOUT: out of sight, the dish was turned on spoken directions from
%      the ground-station operator reading the map. Every calloutInterval_s
%      a direction is called; it is the GCS position at that time
%      (telemetry fix), QUANTISED to azQuant_deg / elQuant_deg (a spoken
%      direction is coarse), acted on verbalLatency_s later.
%   4. WRONG AIRCRAFT (twin V7.3, owner 2026-11-26: "sometimes we mistook
%      another aircraft for ours and aimed the antenna at it"): optional
%      confusion events, a Poisson process of rate confusionRate_per_s over
%      the window; each lasts confusionDuration_s. While an event is active
%      every EYE observation is replaced by the direction of a nearby other
%      aircraft: the true direction turned by (dAz, dEl), dAz = +-U(azMin,
%      azMax), dEl = U(-elMax, elMax), constant for the event. CALLOUT
%      observations (from the GCS map) are never confused.
%   3. A newer observation that arrives first makes older, still-pending
%      ones stale (the operator does not go back to an old callout): any
%      observation arriving at or after a later-measured one is dropped.
%      This also gives the strictly increasing arrival clock Week09 needs.
%
% Inputs
%   track  columns t_s (increasing, >= 0) [s], E_m, N_m, U_m [m],
%          station-relative truth at the GPS fix times
%   op     struct: visualRange_m [m], reactionLatency_s [s],
%          verbalLatency_s [s], calloutInterval_s [s], azQuant_deg [deg],
%          elQuant_deg [deg]; optional confusionRate_per_s [1/s] (0 or
%          absent: none), confusionDuration_s [s], confusionAzMin_deg,
%          confusionAzMax_deg, confusionElMax_deg [deg], confusionSeed;
%          optional confusionFixed [k x 4] = [start_s duration_s dAz_deg
%          dEl_deg] spells given explicitly (V7.4 demonstration scenario)
%
% Output M: struct
%   measurementTime_s, arrivalTime_s  [s] columns, both strictly increasing
%   positionEnu_m   [n x 3] the direction acted on, as a point at the true
%                   range of that fix (only the direction matters for aiming)
%   source          [n x 1] 1 = EYE, 2 = CALLOUT, 3 = EYE on the wrong aircraft
%   confusion       [k x 4] events: start [s], end [s], dAz [deg], dEl [deg]
%   visible         [numel(track.t_s) x 1] logical, range <= visualRange_m
%
% Assumptions / limitations: re-acquisition is immediate once the UAV is
%   inside visualRange_m again (no search time, no hysteresis); the GCS
%   always has the position (the legacy telemetry link has no outage in the
%   twin); callouts are evenly spaced. All ASSUMED, see the CP.
% Validation: tests/unit/test_manual_operator.m (hand-built tracks).
% Source: CP W14 003; owner answers 2026-11-25 (SRC-043).
    t=track.t_s(:); P=[track.E_m(:) track.N_m(:) track.U_m(:)];
    n=numel(t);
    assert(n>=1 && all(diff(t)>0) && t(1)>=0,'operator:InvalidInput','Fix times must increase.');
    need={'visualRange_m','reactionLatency_s','verbalLatency_s','calloutInterval_s','azQuant_deg','elQuant_deg'};
    for k=1:numel(need)
        assert(isfield(op,need{k}) && isscalar(op.(need{k})) && op.(need{k})>=0, ...
            'operator:InvalidInput','Operator field %s must be a nonnegative scalar.',need{k});
    end
    assert(op.calloutInterval_s>0,'operator:InvalidInput','calloutInterval_s must be positive.');
    range_m=sqrt(sum(P.^2,2));
    visible=range_m<=op.visualRange_m;

    % ---- 1. EYE observations: every visible fix ------------------------------
    eyeT=t(visible); eyeZ=P(visible,:);

    % ---- 1b. Wrong-aircraft events (V7.3): EYE observations turned away ----
    ev=zeros(0,4); eyeSrc=ones(numel(eyeT),1);
    if isfield(op,'confusionFixed') && ~isempty(op.confusionFixed)
        F=reshape(op.confusionFixed,[],4);
        assert(all(F(:,2)>0),'operator:InvalidInput','Spell durations must be positive.');
        ev=[F(:,1) F(:,1)+F(:,2) F(:,3) F(:,4)];
    elseif isfield(op,'confusionRate_per_s') && op.confusionRate_per_s>0
        rs=RandStream('mt19937ar','Seed',op.confusionSeed); tc=t(1);
        while true
            tc=tc-log(rand(rs))/op.confusionRate_per_s;
            if tc>t(end), break; end
            sgn=1; if rand(rs)<0.5, sgn=-1; end
            dAz=sgn*(op.confusionAzMin_deg+(op.confusionAzMax_deg-op.confusionAzMin_deg)*rand(rs));
            dEl=(2*rand(rs)-1)*op.confusionElMax_deg;
            ev(end+1,:)=[tc tc+op.confusionDuration_s dAz dEl]; %#ok<AGROW>
        end
    end
    if ~isempty(ev)
        used=false(size(ev,1),1); eyeZ0=eyeZ;     % overlapping spells: the later one wins
        for e=1:size(ev,1)
            in=eyeT>=ev(e,1) & eyeT<ev(e,2); used(e)=any(in);
            for i=find(in)'
                eyeZ(i,:)=turnedPoint(eyeZ0(i,:),ev(e,3),ev(e,4)); eyeSrc(i)=3;
            end
        end
        ev=ev(used,:);                 % only events that met a visible UAV
    end

    % ---- 2. CALLOUT observations: in each run of invisible fixes ------------
    calT=zeros(0,1); calZ=zeros(0,3);
    k=1;
    while k<=n
        if visible(k), k=k+1; continue; end
        j=k; while j<n && ~visible(j+1), j=j+1; end      % run k..j invisible
        tEnd=t(j); if j<n, tEnd=t(j+1); end              % until seen again
        for tc=t(k):op.calloutInterval_s:tEnd-1e-9
            f=find(t<=tc+1e-9,1,'last');                 % GCS fix at the callout
            calT(end+1,1)=t(f); %#ok<AGROW>
            calZ(end+1,:)=quantisedPoint(P(f,:),op.azQuant_deg,op.elQuant_deg); %#ok<AGROW>
        end
        k=j+1;
    end
    [calT,u]=unique(calT); calZ=calZ(u,:);               % one callout per fix

    % ---- 3. Merge by measurement time; drop stale observations ---------------
    mt=[eyeT;calT]; z=[eyeZ;calZ];
    src=[eyeSrc;2*ones(numel(calT),1)];
    at=mt+op.reactionLatency_s*(src~=2)+op.verbalLatency_s*(src==2);
    [mt,o]=sort(mt); z=z(o,:); src=src(o); at=at(o);
    keep=false(size(mt)); earliest=Inf;
    for i=numel(mt):-1:1                                 % newer arrives first -> older stale
        if at(i)<earliest, keep(i)=true; earliest=at(i); end
    end
    M=struct('measurementTime_s',mt(keep),'arrivalTime_s',at(keep), ...
        'positionEnu_m',z(keep,:),'source',src(keep),'visible',visible,'confusion',ev);
end

function q=turnedPoint(p,dAz,dEl)
% the direction of another aircraft: p turned by dAz (clockwise) and dEl,
% at the same range; elevation kept in [0, 89] deg (above the horizon)
    r=norm(p);
    if r==0, q=p; return; end
    az=atan2d(p(1),p(2))+dAz; el=min(89,max(0,asind(p(3)/r)+dEl));
    q=r*[cosd(el)*sind(az) cosd(el)*cosd(az) sind(el)];
end

function q=quantisedPoint(p,qAz,qEl)
% spoken direction: azimuth (clockwise from north) and elevation rounded to
% the given steps, placed at the true range of the fix
    r=norm(p);
    if r==0, q=p; return; end
    az=atan2d(p(1),p(2)); el=asind(p(3)/r);
    if qAz>0, az=qAz*round(az/qAz); end
    if qEl>0, el=qEl*round(el/qEl); end
    q=r*[cosd(el)*sind(az) cosd(el)*cosd(az) sind(el)];
end

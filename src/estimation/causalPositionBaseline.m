function out=causalPositionBaseline(measurementTime_s,arrivalTime_s,positionEnu_m,decisionTime_s)
%CAUSALPOSITIONBASELINE Hold/CV from observations available at decision time.
% ENU metres, monotonic seconds. ASSUMED inputs; no calibrated uncertainty.
% See WEEK09_BASELINE_DESIGN.md. Pure batch function; no tracker side effects.
    clockColumn(measurementTime_s); clockColumn(arrivalTime_s);
    clockColumn(decisionTime_s);
    n=numel(measurementTime_s); m=numel(decisionTime_s);
    if numel(arrivalTime_s)~=n || ~isa(positionEnu_m,'double') || ...
            ~isreal(positionEnu_m) || ~isequal(size(positionEnu_m),[n 3]) || ...
            any(~isfinite(positionEnu_m),'all') || any(arrivalTime_s<measurementTime_s)
        error('week09:InvalidInput','Invalid observation shape, values or arrival ordering.');
    end
    out=struct('heldEnu_m',nan(m,3),'cvEnu_m',nan(m,3), ...
        'available',false(m,1),'velocityInitialized',false(m,1), ...
        'latestObservationIndex',zeros(m,1),'measurementTime_s',nan(m,1), ...
        'positionAge_s',nan(m,1));
    j=0;
    for k=1:m
        while j<n && arrivalTime_s(j+1)<=decisionTime_s(k), j=j+1; end
        if j==0, continue; end
        age=decisionTime_s(k)-measurementTime_s(j);
        held=positionEnu_m(j,:); predicted=held;
        if j>=2
            velocity=(held-positionEnu_m(j-1,:))/(measurementTime_s(j)-measurementTime_s(j-1));
            predicted=held+velocity*age;
            if any(~isfinite(velocity)) || any(~isfinite(predicted))
                error('week09:DerivedOverflow','Velocity or prediction overflow.');
            end
        end
        out.available(k)=true; out.velocityInitialized(k)=j>=2;
        out.latestObservationIndex(k)=j; out.measurementTime_s(k)=measurementTime_s(j);
        out.positionAge_s(k)=age; out.heldEnu_m(k,:)=held; out.cvEnu_m(k,:)=predicted;
    end
end
function clockColumn(x)
    if ~isa(x,'double') || ~isreal(x) || ~ismatrix(x) || size(x,2)~=1 || ...
            any(~isfinite(x)) || any(x<0) || any(diff(x)<=0)
        error('week09:InvalidInput','Clocks must be finite increasing nonnegative double columns.');
    end
end

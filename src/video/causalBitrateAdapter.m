function out=causalBitrateAdapter(s,p)
%CAUSALBITRATEADAPTER Event-driven causal bitrate recommendation (W12-ADAPTER-V1).
%
% Purpose
%   Turn the stream of ARRIVED service probes into bitrate recommendations,
%   using only what the ground station could know at each moment.
%
% Theory (docs/weekly/WEEK12_ADAPTER_DESIGN.md)
%   probe j arrives at a(j)  ->  service estimate (Week11 estimateVideoService)
%   -> payload budget = capacity * utilization / wireExpansion
%      (Week11 videoCapacityBudget)
%   -> one W12-1 bitrateFirstStep call.
%   If no newer probe arrives before the estimate goes stale, one EXPIRY event
%   at tExp = min(a(j)+maxReceiveAge, m(j)+maxMetricAge) feeds "unknown" (NaN).
%
% Inputs
%   s  struct of column vectors, ARRIVED probes only (Week11 format):
%      intervalStart_s [s], metricTime_s [s], arrivalTime_s [s],
%      served_bits [bit, NaN allowed], saturated [logical]
%   p  struct: maxMetricAge_s, maxReceiveAge_s [s]; wireExpansion [-];
%      utilization [-]; target_bps, initial_bps [bit/s]; ladder_bps [bit/s,
%      column]; requiredRecoveryEvents [-]; initialRecoveryCount [-]
%
% Outputs
%   out  struct of column vectors, one row per event in time order:
%        time_s, kind ("PROBE"/"EXPIRY"), probeIndex, available,
%        capacity_bps, metricAge_s, receiveAge_s, payloadBudget_bps,
%        rateBefore_bps, countBefore, rate_bps, recoveryCount, status
%
% Assumptions
%   Synthetic (ASSUMED) inputs; the recommendation takes effect at its event
%   time; zero is a simulation suspension recommendation, not an encoder
%   command. No truth, no future probe, no RF/LQE calibration.
%
% Validation
%   tests/unit/test_causal_bitrate_adapter.m and the independent Python
%   replay scripts/week12_adapter_expectations.py.
%
% Source: frozen design WEEK12_ADAPTER_DESIGN.md (AI-authored, human review
%   NOT RECORDED).

    % ---- 1. Check the parameter struct (fail before doing anything) -------
    need={'maxMetricAge_s','maxReceiveAge_s','wireExpansion','utilization', ...
        'target_bps','ladder_bps','requiredRecoveryEvents','initial_bps', ...
        'initialRecoveryCount'};
    if ~isstruct(p) || ~isscalar(p) || ~all(isfield(p,need))
        error('week12:InvalidInput','Adapter parameters are incomplete.');
    end

    % ---- 2. Service estimate at every arrival time (Week11 function) ------
    % estimateVideoService validates the probe struct itself: strictly
    % increasing clocks, arrival after metric time, positive age limits.
    a=s.arrivalTime_s;
    est=estimateVideoService(s,a,p.maxMetricAge_s,p.maxReceiveAge_s);
    n=numel(a);

    % Expiry time of each probe's estimate: the earlier of the two age limits.
    tExp=min(a+p.maxReceiveAge_s,s.metricTime_s+p.maxMetricAge_s);

    % ---- 3. Event loop: state = (rate, recovery count) --------------------
    rate=p.initial_bps; count=p.initialRecoveryCount;
    rows=cell(0,13);
    for j=1:n
        % 3a. PROBE event: exactly one kernel call for this distinct arrival.
        % At its own arrival time the latest arrived probe is probe j.
        if est.available(j)
            v=videoCapacityBudget(est.capacity_bps(j),p.wireExpansion,p.utilization,p.target_bps);
            budget=v.payloadBudget_bps;
        else
            budget=NaN;  % unavailable: missing, unsaturated or already stale
        end
        o=bitrateFirstStep(rate,count,budget,p.ladder_bps,p.requiredRecoveryEvents);
        rows(end+1,:)={a(j),"PROBE",j,est.available(j),est.capacity_bps(j), ...
            est.metricAge_s(j),est.receiveAge_s(j),budget,rate,count, ...
            o.bitrate_bps,o.recoveryCount,o.status}; %#ok<AGROW>
        rate=o.bitrate_bps; count=o.recoveryCount;

        % 3b. EXPIRY event: only if this probe left the budget KNOWN and no
        % newer probe arrives before its estimate goes stale.
        nextArrival=Inf; if j<n, nextArrival=a(j+1); end
        if est.available(j) && nextArrival>tExp(j)
            o=bitrateFirstStep(rate,count,NaN,p.ladder_bps,p.requiredRecoveryEvents);
            rows(end+1,:)={tExp(j),"EXPIRY",j,false,NaN, ...
                tExp(j)-s.metricTime_s(j),tExp(j)-a(j),NaN,rate,count, ...
                o.bitrate_bps,o.recoveryCount,o.status}; %#ok<AGROW>
            rate=o.bitrate_bps; count=o.recoveryCount;
        end
    end

    % ---- 4. Pack the event table as a struct of columns -------------------
    names={'time_s','kind','probeIndex','available','capacity_bps', ...
        'metricAge_s','receiveAge_s','payloadBudget_bps','rateBefore_bps', ...
        'countBefore','rate_bps','recoveryCount','status'};
    out=struct();
    for k=1:numel(names)
        col=rows(:,k);
        if any(k==[2 13]), out.(names{k})=string(col);
        elseif k==4, out.(names{k})=logical(cell2mat(col));
        else, out.(names{k})=cell2mat(col);
        end
        if isempty(rows)  % keep column shape for zero arrivals
            if any(k==[2 13]), out.(names{k})=strings(0,1);
            elseif k==4, out.(names{k})=false(0,1);
            else, out.(names{k})=zeros(0,1);
            end
        end
    end
end

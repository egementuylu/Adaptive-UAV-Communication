function out=lqeBitrateController(r,p)
%LQEBITRATECONTROLLER Video bitrate controller driven by radio reports and the LQE (CP TWIN 004, 2e).
%
% Purpose
%   Twin V7 replaces the Week12 adapter's input (a saturated probe that
%   measured the modelled capacity exactly over each second) with what a
%   ground station can really read: the radio's own capacity report, late
%   and noisy, and the link-quality estimate (LQE) of the video link. The
%   LQE state gates the decision; the encoder applies it after a lag.
%
% Theory (one decision per report arrival t_j)
%   budget  b = c_j * utilization / wireExpansion                 (Week11)
%   rung    r_b = highest ladder rung <= min(b, target) (0 when b < the
%           lowest non-zero rung)
%   LQE     state q_j; a report whose LQE is not VALID for >= staleAsBad_s
%           counts as BAD (no data is not good news)
%   q = BAD       -> r_b is capped at the lowest non-zero rung
%   up gate       upGate "GOOD" (V7): an up step needs q = GOOD;
%                 upGate "NOT_BAD" (V7.1): any state except BAD
%   r_b < rate    -> step DOWN to r_b at once (asymmetric: down is fast)
%   otherwise     -> step UP one rung only if q = GOOD, b >= (1+upMargin) x
%                    next rung has held for >= upHold_s, and >= holdDown_s
%                    have passed since the last down step
%   the encoder applies a decision at t_j + encoderLag_s
%
% Inputs
%   r  struct of column vectors, one row per report, arrival order:
%      arrival_s [s] strictly increasing, capacity_bps [bit/s] >= 0 (the
%      radio's reported capacity), lqeState (string GOOD/MARGINAL/BAD/
%      UNKNOWN), lqeValid (logical: LQE availability VALID at t_j)
%   p  struct: ladder_bps (column, ascending, first 0) [bit/s];
%      utilization, wireExpansion [-]; target_bps, initial_bps [bit/s];
%      upMargin [-]; upHold_s, holdDown_s, staleAsBad_s, encoderLag_s [s];
%      optional upGate "GOOD" (default) or "NOT_BAD"
%
% Outputs
%   out  struct of column vectors, one row per report:
%        time_s, effectiveTime_s, budget_bps, lqeState, gateState,
%        rateBefore_bps, rate_bps, action ("DOWN"/"UP"/"HOLD")
%
% Assumptions
%   Structure from the open-source OpenIPC adaptive-link (relative up
%   margin, hold-down timer; LITERATURE/open source); every value ASSUMED
%   (config/week14_twin_design_v7.json). Zero is a simulation suspension,
%   not an encoder command. No truth enters: only reports and LQE states.
%
% Validation: tests/unit/test_lqe_bitrate_controller.m (hand sequences).
    need={'ladder_bps','utilization','wireExpansion','target_bps','initial_bps', ...
        'upMargin','upHold_s','holdDown_s','staleAsBad_s','encoderLag_s'};
    if ~isstruct(p) || ~isscalar(p) || ~all(isfield(p,need))
        error('twin7:InvalidInput','Controller parameters are incomplete.');
    end
    L=p.ladder_bps(:);
    if L(1)~=0 || any(diff(L)<=0) || ~any(L==p.initial_bps) || ~any(L==p.target_bps)
        error('twin7:InvalidInput','Ladder must start at 0, ascend and contain initial and target.');
    end
    upGate="GOOD"; if isfield(p,'upGate'), upGate=string(p.upGate); end
    if ~isscalar(upGate) || ~ismember(upGate,["GOOD","NOT_BAD"])
        error('twin7:InvalidInput','upGate must be GOOD or NOT_BAD.');
    end
    a=r.arrival_s(:); n=numel(a);
    if any(~isfinite(a)) || any(diff(a)<=0), error('twin7:InvalidInput','Arrivals must increase.'); end
    if any(r.capacity_bps<0) || any(isnan(r.capacity_bps)), error('twin7:InvalidInput','Capacity must be >= 0.'); end
    if any(~ismember(string(r.lqeState),["GOOD","MARGINAL","BAD","UNKNOWN"]))
        error('twin7:InvalidInput','Unknown LQE state.');
    end

    rate=p.initial_bps; lastDown=-Inf; upSince=NaN; invalidSince=NaN;
    z=zeros(n,1); out=struct('time_s',a,'effectiveTime_s',a+p.encoderLag_s,'budget_bps',z, ...
        'lqeState',string(r.lqeState(:)),'gateState',strings(n,1),'rateBefore_bps',z,'rate_bps',z, ...
        'action',strings(n,1));
    for j=1:n
        t=a(j); q=string(r.lqeState(j));
        if r.lqeValid(j), invalidSince=NaN; elseif isnan(invalidSince), invalidSince=t; end
        if ~r.lqeValid(j) && t-invalidSince>=p.staleAsBad_s, q="BAD"; end

        b=r.capacity_bps(j)*p.utilization/p.wireExpansion;
        rb=L(find(L<=min(b,p.target_bps),1,'last'));
        if q=="BAD", rb=min(rb,L(2)); end

        before=rate; action="HOLD";
        if rb<rate
            rate=rb; lastDown=t; upSince=NaN; action="DOWN";
        elseif rate<p.target_bps
            next=L(find(L>rate,1,'first'));
            gateOk=q=="GOOD" || (upGate=="NOT_BAD" && q~="BAD");
            ok=gateOk && b>=(1+p.upMargin)*next && t-lastDown>=p.holdDown_s;
            if ~ok, upSince=NaN;
            else
                if isnan(upSince), upSince=t; end
                if t-upSince>=p.upHold_s
                    rate=next; upSince=NaN; action="UP";      % one rung; the next one must hold again
                end
            end
        else
            upSince=NaN;
        end
        out.budget_bps(j)=b; out.gateState(j)=q; out.rateBefore_bps(j)=before;
        out.rate_bps(j)=rate; out.action(j)=action;
    end
end

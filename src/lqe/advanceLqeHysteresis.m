function memory=advanceLqeHysteresis(memory,score,arrival,s)
% Pure arrival-event classification helper. Caller cancels stale-gap memory.
% Does not filter metrics,advance time or act on a physical system.
    if ~isstruct(memory) || ~isscalar(memory) || ...
            ~isequal(sort(fieldnames(memory)),sort({'state';'candidate';'since'}))
        error('week10:InvalidMemory','Explicit state/candidate/since required.');
    end
    state=string(memory.state); candidate=string(memory.candidate); since=memory.since;
    if ~isscalar(state) || ~any(state==["UNKNOWN","BAD","MARGINAL","GOOD"]) || ...
            ~isscalar(candidate) || ~any(candidate==["NONE","MARGINAL","GOOD"]) || ...
            ~isa(since,'double') || ~isscalar(since) || ~isreal(since)
        error('week10:InvalidMemory','Invalid hysteresis memory.');
    end
    if ~isa(arrival,'double') || ~isscalar(arrival) || ~isreal(arrival) || ~isfinite(arrival) || arrival<0 || ...
            ~isa(score,'double') || ~isscalar(score) || ~isreal(score) || ~isfinite(score) || score<0 || score>1+1e-12
        error('week10:InvalidStateInput','Finite score/time required.');
    end
    if (candidate=="NONE" && ~isnan(since)) || ...
            (candidate~="NONE" && (~isfinite(since) || since<0 || since>arrival))
        error('week10:InvalidMemory','Invalid candidate timestamp.');
    end
    if state=="UNKNOWN"
        state="MARGINAL"; if score<=s.badEnter, state="BAD"; end
        candidate="NONE"; since=NaN;
    end
    target="NONE";
    if score<=s.badEnter
        state="BAD";
    elseif state=="GOOD" && score<s.goodExit
        state="MARGINAL";
    elseif state=="BAD" && score>=s.badExit
        target="MARGINAL";
    elseif state=="MARGINAL" && score>=s.goodEnter
        target="GOOD";
    end
    if target=="NONE"
        candidate="NONE"; since=NaN;
    elseif candidate~=target
        candidate=target; since=arrival;
    elseif arrival-since>=s.recoveryDwell_s
        state=target; candidate="NONE"; since=NaN;
    end
    memory=struct('state',state,'candidate',candidate,'since',since);
end

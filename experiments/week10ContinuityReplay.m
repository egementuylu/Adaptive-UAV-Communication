function [receipts,rows]=week10ContinuityReplay
% Frozen W10-RECEIVE-CONTINUITY-V1; all timestamps/thresholds ASSUMED.
    ids=["boundary","irregular","empty"];
    inputs={[.25;1.25;3],[0;.7;2.4;6;9],zeros(0,1)}; limits=[1 .5 1];
    clocks={[0;.25;1.24;1.25;2.25;2.2501;3;4;4.01], ...
        [0;.5;.5001;.7;1.2;1.2001;2.4;6;9;10],[0;1;10]};
    receipts=table; rows=table;
    for i=1:3
        r=inputs{i}; d=clocks{i}; o=telemetryContinuity(r,d,limits(i));
        receipts=[receipts;table(repmat(ids(i),numel(r),1),(1:numel(r))',r, ...
            'VariableNames',{'caseID','receptionIndex','receiveTime_s'})]; %#ok<AGROW>
        row=table(repmat(ids(i),numel(d),1),d,repmat(limits(i),numel(d),1),double(o.hasReception), ...
            o.latestReceptionIndex,o.latestReceiveTime_s,o.receiveAge_s,double(o.isFresh),o.state, ...
            'VariableNames',{'caseID','decisionTime_s','maxAge_s','hasReception','latestReceptionIndex', ...
            'latestReceiveTime_s','receiveAge_s','isFresh','state'});
        rows=[rows;row]; %#ok<AGROW>
    end
end

function [truth,probes,decisions]=week12KernelPreview()
%WEEK12KERNELPREVIEW Kernel-level replay of the frozen W12-3 benchmark cases.
% Purpose: produce the per-probe record that the precommitted expectations in
%   docs/weekly/WEEK12_BENCHMARK_PRECOMMIT.md describe, using the REAL
%   videoCapacityBudget and bitrateFirstStep, for display and audit.
% Scope: KERNEL LEVEL ONLY. One bitrateFirstStep call per ARRIVED probe, no
%   W12-2 adapter freshness logic, no queue. This is NOT the W12-4 fixed
%   versus adaptive result and must not be scored as one.
% Inputs: none; reads config/week12_benchmark_design.json.
% Outputs (column names: config/week12_kernel_preview_schema.json):
%   truth     - piecewise-constant true capacity per case [s, s, bit/s]
%   probes    - every probe, arrived or not [s, bit, flags]
%   decisions - one row per kernel call [bit/s, counts, status]
% Assumptions: inputs ASSUMED (synthetic); capacity = served_bits divided by
%   the probe interval, only for saturated probes with finite served_bits
%   (WEEK11 service estimate); a recommendation takes effect at probe arrival.
% Validation: tests/unit/test_week12_kernel_preview.m and the independent
%   Python audit scripts/week12_kernel_preview_audit.py.
    root=fileparts(fileparts(mfilename('fullpath')));
    c=jsondecode(fileread(fullfile(root,'config','week12_benchmark_design.json')));
    p=c.inherited;dt=p.interval_s;n=round(p.duration_s/dt);
    horizon=c.scoringHorizon.end_s;
    T=cell(0,5);P=cell(0,9);D=cell(0,12);
    for z=1:numel(c.cases)
        id=string(c.cases(z).caseID);s=c.cases(z).truthSegments;f=c.cases(z).observationFaults;
        for k=1:size(s,1)
            T(end+1,:)={id,k,s(k,1),s(k,2),s(k,3)}; %#ok<AGROW>
        end
        rate=c.policies.adaptive.initialPayload_bps;count=c.policies.adaptive.initialRecoveryCount;
        for i=1:n
            a=(i-1)*dt;b=i*dt;arrival=b+p.probeDelay_s;
            % exact integral of the piecewise-constant truth over [a,b)
            served=p.probeFactors(mod(i-1,3)+1)*sum(max(0,min(b,s(:,2))-max(a,s(:,1))).*s(:,3));
            saturated=true;arrived=true;fault="none";
            for j=1:numel(f)
                if b>f(j).metricTimeAfter_s && b<=f(j).metricTimeAtOrBefore_s
                    switch f(j).type
                        case 'served_bits_NaN',served=NaN;
                        case 'saturated_false',saturated=false;
                        case 'not_arrived',arrived=false;
                        otherwise,error('week12:UnknownFault','Unknown fault type %s.',f(j).type);
                    end
                    if fault=="none",fault=string(f(j).type);else,fault=fault+"+"+f(j).type;end
                end
            end
            P(end+1,:)={id,i,a,b,arrival,served,double(saturated),double(arrived),fault}; %#ok<AGROW>
            if ~arrived,continue;end
            capacity=NaN;
            if saturated && ~isnan(served),capacity=served/dt;end
            v=videoCapacityBudget(capacity,p.wireExpansion,p.utilization,p.target_bps);
            o=bitrateFirstStep(rate,count,v.payloadBudget_bps,c.ladder_bps,c.requiredRecoveryEvents);
            D(end+1,:)={id,i,arrival,capacity,v.payloadBudget_bps,v.status,rate,count, ...
                o.bitrate_bps,o.recoveryCount,o.status,double(arrival>horizon)}; %#ok<AGROW>
            rate=o.bitrate_bps;count=o.recoveryCount;
        end
    end
    schema=jsondecode(fileread(fullfile(root,'config','week12_kernel_preview_schema.json')));
    truth=cell2table(T,'VariableNames',schema.truth');
    probes=cell2table(P,'VariableNames',schema.probes');
    decisions=cell2table(D,'VariableNames',schema.decisions');
    % text columns as string arrays, independent of cell2table type rules
    truth.caseID=string(truth.caseID);
    probes.caseID=string(probes.caseID);probes.fault=string(probes.fault);
    decisions.caseID=string(decisions.caseID);decisions.budgetStatus=string(decisions.budgetStatus);
    decisions.status=string(decisions.status);
end

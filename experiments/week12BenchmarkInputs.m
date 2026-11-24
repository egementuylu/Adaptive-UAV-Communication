function cases=week12BenchmarkInputs()
%WEEK12BENCHMARKINPUTS Frozen W12-3 cases as truth segments + probe records.
%
% Purpose
%   One shared generator of the precommitted benchmark inputs, so the W12-2
%   adapter tests and the W12-4 fixed-vs-adaptive run see IDENTICAL inputs.
%
% Theory (docs/weekly/WEEK12_BENCHMARK_PRECOMMIT.md, probe model)
%   probe i covers [i-1, i) s; served_bits(i) = probeFactor(i) * integral of
%   the piecewise-constant truth over that interval (exact, so off-grid truth
%   changes are handled); metric time = i s; arrival = i + probeDelay s.
%   Observation faults then mark probes NaN, unsaturated or not arrived.
%
% Output
%   cases(z).caseID        string
%   cases(z).truth         [start_s end_s capacity_bps] rows
%   cases(z).all           every probe (struct of columns, incl. arrived flag)
%   cases(z).arrived       only arrived probes, in the Week11 probe format
%                          accepted by estimateVideoService / the adapter
%   cases(z).config        the decoded frozen JSON (shared by all cases)
%
% Assumptions: inputs ASSUMED (synthetic). Truth is returned for the queue
%   and scoring only; the controller must never see it.
% Validation: tests/unit/test_causal_bitrate_adapter.m (probe values against
%   the kernel-level preview pack) and the Python replay.
    root=fileparts(fileparts(mfilename('fullpath')));
    c=jsondecode(fileread(fullfile(root,'config','week12_benchmark_design.json')));
    p=c.inherited; dt=p.interval_s; n=round(p.duration_s/dt);
    cases=struct('caseID',{},'truth',{},'all',{},'arrived',{},'config',{});
    for z=1:numel(c.cases)
        seg=c.cases(z).truthSegments; f=c.cases(z).observationFaults;
        A=struct('intervalStart_s',zeros(n,1),'metricTime_s',zeros(n,1), ...
            'arrivalTime_s',zeros(n,1),'served_bits',zeros(n,1), ...
            'saturated',true(n,1),'arrived',true(n,1),'fault',repmat("none",n,1));
        for i=1:n
            t0=(i-1)*dt; t1=i*dt;
            % exact integral of the piecewise-constant truth over [t0, t1)
            bits=sum(max(0,min(t1,seg(:,2))-max(t0,seg(:,1))).*seg(:,3));
            A.intervalStart_s(i)=t0; A.metricTime_s(i)=t1;
            A.arrivalTime_s(i)=t1+p.probeDelay_s;
            A.served_bits(i)=p.probeFactors(mod(i-1,3)+1)*bits;
            for j=1:numel(f)
                % faults select probes by metric time in (after, atOrBefore]
                if t1>f(j).metricTimeAfter_s && t1<=f(j).metricTimeAtOrBefore_s
                    switch f(j).type
                        case 'served_bits_NaN', A.served_bits(i)=NaN;
                        case 'saturated_false', A.saturated(i)=false;
                        case 'not_arrived',     A.arrived(i)=false;
                        otherwise, error('week12:UnknownFault','Unknown fault %s.',f(j).type);
                    end
                    A.fault(i)=string(f(j).type);
                end
            end
        end
        k=A.arrived;  % the ground station only ever sees these
        S=struct('intervalStart_s',A.intervalStart_s(k),'metricTime_s',A.metricTime_s(k), ...
            'arrivalTime_s',A.arrivalTime_s(k),'served_bits',A.served_bits(k), ...
            'saturated',A.saturated(k));
        cases(z).caseID=string(c.cases(z).caseID); cases(z).truth=seg;
        cases(z).all=A; cases(z).arrived=S; cases(z).config=c;
    end
end

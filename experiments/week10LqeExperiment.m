function [observations,rows]=week10LqeExperiment(divisor,mutateVideo)
% Frozen synthetic W10-TRANSPARENT-LQE-V1,not hardware quality accuracy.
    if nargin<1, divisor=4; end
    if nargin<2, mutateVideo=false; end
    assert(isscalar(divisor) && any(divisor==[4 8]),'Frozen grids only.');
    assert(islogical(mutateVideo) && isscalar(mutateVideo),'Logical diagnostic required.');
    root=fileparts(fileparts(mfilename('fullpath')));
    cfg=jsondecode(fileread(fullfile(root,'config','week10_lqe_design.json')));
    schema=jsondecode(fileread(fullfile(root,'config','week10_lqe_schema.json')));
    spec=week10LqeSpec(cfg); d=(0:31*divisor)'/divisor;
    observations=table; rows=table;
    for name=["healthy","degrade_recover","missing","gap","jitter"]
        for link=["telemetry","video"]
            i=(1:30)'; if name=="gap", i(i>=11 & i<=15)=[]; end
            t=double(i); a=t+.1; if link=="video", a=t+.2; end
            signal=20+zeros(size(t)); delivered=100+zeros(size(t)); sent=delivered;
            if name=="degrade_recover"
                bad=i>=9 & i<=17; signal(bad)=-10; delivered(bad)=50;
            elseif name=="missing"
                signal(i>=11 & i<=16)=NaN;
            elseif name=="jitter"
                signal=18-4*mod(i,2); delivered=100-10*mod(i,2);
                a=t+.1+.1*mod(i,3); if link=="video", a=t+.15+.1*mod(i,3); end
            end
            if mutateVideo && link=="video", signal(:)=-10; delivered(:)=0; end
            samples=struct('intervalStart_s',t-1,'metricTime_s',t,'arrivalTime_s',a, ...
                'signalProxy_dB',signal,'deliveredCount',delivered,'sentCount',sent);
            obs=table(repmat(name,numel(t),1),repmat(link,numel(t),1),i,t-1,t,a,signal,delivered,sent, ...
                'VariableNames',schema.observations');
            observations=[observations;obs]; %#ok<AGROW>
            o=transparentLinkQuality(samples,d,spec);
            for method=["instant","filtered","hysteresis"]
                tab=table(repmat(name,numel(d),1),repmat(link,numel(d),1),repmat(method,numel(d),1), ...
                    'VariableNames',{'caseID','link','method'});
                for k=4:numel(schema.decisions)
                    f=schema.decisions{k};
                    switch f
                        case 'score'
                            if method=="instant", v=o.instantScore; else, v=o.filteredScore; end
                        case 'compositeLowerBound'
                            if method=="instant", v=o.instantCompositeLowerBound; else, v=o.filteredCompositeLowerBound; end
                        case 'state'
                            if method=="instant", v=o.instantState; elseif method=="filtered", v=o.filteredState; else, v=o.hysteresisState; end
                        case 'candidateState'
                            v=o.candidateState; if method~="hysteresis", v(:)="NONE"; end
                        case 'candidateSince_s'
                            v=o.candidateSince_s; if method~="hysteresis", v(:)=NaN; end
                        case 'filterUpdateCount'
                            v=o.filterUpdateCount; if method=="instant", v(:)=0; end
                        otherwise
                            v=o.(f);
                            if method=="instant" && startsWith(f,'filtered'), v(:)=NaN; end
                    end
                    if islogical(v), v=double(v); end
                    tab.(f)=v;
                end
                rows=[rows;tab]; %#ok<AGROW>
            end
        end
    end
end

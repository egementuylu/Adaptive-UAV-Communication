function M=week13MonteCarlo(trackDir,runsPerCell)
%WEEK13MONTECARLO W13-4 Monte Carlo over the frozen Week13 design.
%
% Purpose
%   Run week13InteractionRun for every cell (trajectory window x outage
%   duration x predictor x outage start rule) with the uncertain inputs drawn
%   uniformly from their configured ranges, and summarise each cell.
%
% Inputs
%   trackDir     folder OUTSIDE the repository holding B0_track.csv,
%                B0_summary.json, B1_track.csv, B1_summary.json written by
%                scripts/week13_extract_trajectory.py (coordinates)
%   runsPerCell  optional; default cfg.monteCarlo.runsPerCell
%
% Output M: runs (one row per run: factors, drawn inputs, metrics),
%   cells (mean, 5/50/95 % and batch-mean standard error of each metric),
%   tracks (SHA-256 identities of the inputs, no coordinates).
%
% Reproducibility: run r of cell c uses seed seedBase + 100000*c + r; the
%   uniform draws and the position noise both come from that seed.
    root=fileparts(fileparts(mfilename('fullpath')));
    cfg=jsondecode(fileread(fullfile(root,'config','week13_interaction_design.json')));
    cfg.week12=jsondecode(fileread(fullfile(root,'config','week12_benchmark_design.json')));
    if nargin<2, runsPerCell=cfg.monteCarlo.runsPerCell; end
    w=cfg.timing.windowDuration_s; items=cfg.trajectories.items;
    durations=cfg.telemetryOutage.durations_s(:)'; preds=string(cfg.predictors(:)');
    rules=string(cfg.telemetryOutage.startRules(:)');
    names=fieldnames(metricTemplate()); rows={}; cellRows={}; tracks={}; c=0;
    % Parallel pool when the Parallel Computing Toolbox is licensed; results do
    % not depend on it because every run has its own seed.
    workers=0;
    if license('test','Distrib_Computing_Toolbox') && ~isempty(ver('parallel'))
        if isempty(gcp('nocreate')), parpool; end
        workers=Inf;
    end
    % load and check every window BEFORE any run, so a bad input fails at once
    W=cell(numel(items),3);
    for it=1:numel(items), [W{it,1},W{it,2},W{it,3}]=loadWindow(trackDir,items(it),w); end
    for it=1:numel(items)
        [track,peak,id]=W{it,:};
        tracks(end+1,:)={string(items(it).id),id.log,id.track,id.start_s}; %#ok<AGROW>
        for D=durations
            for pr=preds
                for rule=rules
                    c=c+1; X=zeros(runsPerCell,numel(names)); F=zeros(runsPerCell,9);
                    seed0=cfg.monteCarlo.seedBase+100000*c;
                    parfor (r=1:runsPerCell,workers)   % serial when no pool is available
                        [o,f]=drawOptions(cfg,seed0+r,pr,D,rule,peak,w);
                        R=week13InteractionRun(track,cfg,o);
                        X(r,:)=cellfun(@(n)R.summary.(n),names)'; F(r,:)=f;
                    end
                    for r=1:runsPerCell
                        rows(end+1,:)=[{string(items(it).id),D,pr,rule,c,r},num2cell(F(r,:)),num2cell(X(r,:))]; %#ok<AGROW>
                    end
                    cellRows(end+1,:)=[{string(items(it).id),D,pr,rule,c,runsPerCell},summarise(X)]; %#ok<AGROW>
                end
            end
        end
    end
    fNames={'outageStart_s','beamwidth_deg','mountOffsetAz_deg','mountOffsetEl_deg', ...
        'noiseSigma_m','observationLatency_s','commandLatency_s','macEfficiency','sensitivityTolerance_dB'};
    M.runs=cell2table(rows,'VariableNames',[{'trajectory','outage_s','predictor','startRule','cell','run'},fNames,names']);
    stat={}; for n=names', for s=["mean","p05","p50","p95","se"], stat{end+1}=char(n+"_"+s); end, end %#ok<AGROW>
    M.cells=cell2table(cellRows,'VariableNames',[{'trajectory','outage_s','predictor','startRule','cell','runs'},stat]);
    M.tracks=cell2table(tracks,'VariableNames',{'trajectory','logSha256','trackSha256','windowStart_s'});
end

function m=metricTemplate()
    m=struct('videoPointingLossMean_dB',0,'videoPointingLossP95_dB',0,'timeBelowTopModulation_s',0, ...
        'timeVideoOut_s',0,'capacityMean_bps',0,'deliveredFixed_bits',0,'droppedFixed_bits',0, ...
        'deliveredAdaptive_bits',0,'droppedAdaptive_bits',0,'telemetryPointingLossP95_dB',0, ...
        'maxPositionAge_s',0);
end

function [track,peak,id]=loadWindow(dirName,item,w)
    % Station-relative window of one log; returns the time of peak azimuth rate.
    tag=extractBefore(string(item.id),"_");
    S=jsondecode(fileread(fullfile(dirName,tag+"_summary.json")));
    T=readtable(fullfile(dirName,tag+"_track.csv"));
    win=S.windows.(item.window);
    % start on a stored sample: the latest one at or before the rule's start
    % (the closest-pass rule can shift a window to end at the track end, which
    % is not always a sample time; flooring keeps the full 120 s covered)
    s=T.time_s(find(T.time_s<=win.start_s+1e-5,1,'last'));
    k=T.time_s>=s & T.time_s<=s+w+0.5;
    assert(T.time_s(find(k,1,'last'))>=s+w-1e-6,'week13:ShortWindow','Track does not cover the window.');
    track=struct('t_s',T.time_s(k)-s,'E_m',T.E_m(k),'N_m',T.N_m(k),'U_m',T.U_m(k));
    az=T.az_deg(k); t=track.t_s; rngM=T.range_m(k);
    d=abs(mod(diff(az)+180,360)-180)./diff(t); d(rngM(2:end)<=30 | rngM(1:end-1)<=30)=0;
    [~,j]=max(d); peak=t(j);
    id=struct('log',string(S.log.sha256),'track',string(S.track.sha256),'start_s',s);
end

function [o,f]=drawOptions(cfg,seed,pr,D,rule,peak,w)
    rs=RandStream('mt19937ar','Seed',seed); u=@(r)r(1)+(r(2)-r(1))*rand(rs);
    v=cfg.video; g=v.groundPattern; m=v.modulation;
    if rule=="peakRate", start=min(peak,w-D); else, start=u([0 w-D]); end
    o=struct('predictor',pr,'outageStart_s',start,'outageDuration_s',D, ...
        'beamwidth_deg',u(g.beamwidth_deg.mcRange),'mountOffsetAz_deg',u(g.mountOffset_deg.mcRange), ...
        'mountOffsetEl_deg',u(g.mountOffset_deg.mcRange),'noiseSigma_m',u(cfg.position.noiseSigma_m.mcRange), ...
        'observationLatency_s',u(cfg.position.observationLatency_s.mcRange), ...
        'commandLatency_s',u(cfg.tracker.commandLatency_s.mcRange),'macEfficiency',u(m.macEfficiencyRange), ...
        'sensitivityTolerance_dB',u(m.sensitivityTolerance_dB.mcRange),'seed',seed);
    f=[o.outageStart_s o.beamwidth_deg o.mountOffsetAz_deg o.mountOffsetEl_deg o.noiseSigma_m ...
        o.observationLatency_s o.commandLatency_s o.macEfficiency o.sensitivityTolerance_dB];
end

function s=summarise(X)
    % per metric: mean, 5/50/95 % (nearest rank) and 10-batch standard error
    n=size(X,1); b=max(1,floor(n/10)); s={};
    for j=1:size(X,2)
        x=sort(X(:,j)); q=@(p)x(max(1,ceil(p*n)));
        bm=arrayfun(@(k)mean(X((k-1)*b+1:min(k*b,n),j)),1:floor(n/b));
        s=[s,{mean(X(:,j)),q(0.05),q(0.5),q(0.95),std(bm)/sqrt(numel(bm))}]; %#ok<AGROW>
    end
end

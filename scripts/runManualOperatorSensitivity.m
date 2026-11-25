function result=runManualOperatorSensitivity(out,trackDir,seeds)
%RUNMANUALOPERATORSENSITIVITY How much do the hand-operator values matter? (CP W14 003)
%
%   runManualOperatorSensitivity('E:\manual-sens','E:\...\week13-tracks')
%   runManualOperatorSensitivity(out,trackDir,10)      fewer seeds (default 20)
%
% The realistic hand operator of the old system ("legacy_manual",
% config/week14_twin_design_v3.json) has two owner-discussed values:
%   visualRange_m   USER_RECORDED 500-800 m      -> swept 500 / 650 / 800
%   wobbleSigma_deg ASSUMED (owner: scan a range) -> swept 2 / 4 / 6
% For each window (B1 landing, B0 fast pass, 3 km line) and each of the 9
% value pairs it runs digitalTwinRun with `seeds` different seeds (the
% wobble is random) and writes into the NEW folder `out`:
%   runs.csv        one row per run (window, values, seed, Week13 metrics)
%   cells.csv       per window and value pair: mean, median and nearest-rank
%                   p95 of each metric over the seeds
%   experiment.json design ID, source commit/tree, provenance labels
% Every other input is the frozen V3 value. Everything SIMULATED.
    if nargin<3 || isempty(seeds), seeds=20; end
    root=fileparts(fileparts(mfilename('fullpath')));old=pwd;cl=onCleanup(@()cd(old));cd(root); %#ok<NASGU>
    out=char(java.io.File(out).getCanonicalPath());
    assert(~strcmpi(out,root)&&~startsWith(lower(out),[lower(root) filesep]),'Output must be outside the repository.');
    git=sprintf('git -c safe.directory="%s" ',root);
    startupProject;addpath(fullfile(root,'experiments'));
    week06SourceGuard(root);[ec,status]=system([git 'status --porcelain']);assert(ec==0&&isempty(strtrim(status)),status);
    week06ExclusiveDirectory(out);

    cfg=jsondecode(fileread(fullfile(root,'config','week13_interaction_design.json')));
    cfg.week12=jsondecode(fileread(fullfile(root,'config','week12_benchmark_design.json')));
    twin=jsondecode(fileread(fullfile(root,'config','week14_twin_design_v3.json')));
    twin.lqe=jsondecode(fileread(fullfile(root,'config','week10_lqe_design.json')));
    w=cfg.timing.windowDuration_s;
    windows=["B1_landing","B0_maxRate","SYN_far3km"];
    ranges=[500 650 800]; sigmas=[2 4 6];
    metrics={'videoPointingLossMean_dB','videoPointingLossP95_dB','timeBelowTopModulation_s', ...
        'timeVideoOut_s','capacityMean_bps','droppedFixed_bits','droppedAdaptive_bits', ...
        'timeOperatorOutOfSight_s'};

    rows={}; t0=tic;
    for wi=1:numel(windows)
        track=twinTrack(twin,windows(wi),trackDir,w);
        for r=ranges
            for s=sigmas
                for k=1:seeds
                    o=rmfield(twin.nominal,'class');
                    o.predictor="hold"; o.outageDuration_s=0; o.outageStart_s=0;
                    [c,t,o]=twinConfiguration(cfg,twin,"legacy_manual",o);
                    o.operator.visualRange_m=r; o.operator.wobbleSigma_deg=s;
                    o.seed=twin.nominal.seed+k-1;
                    T=digitalTwinRun(track,c,t,o);
                    v=cellfun(@(f)T.summary.(f),metrics);
                    rows(end+1,:)=[{windows(wi),r,s,o.seed},num2cell(v)]; %#ok<AGROW>
                end
                fprintf('MANUAL %-11s range %3d m sigma %d deg: %d runs (%.0f s)\n',windows(wi),r,s,seeds,toc(t0));
            end
        end
    end
    runs=cell2table(rows,'VariableNames',[{'window','visualRange_m','wobbleSigma_deg','seed'},metrics]);
    writetable(runs,fullfile(out,'runs.csv'));

    % ---- per-cell statistics over the seeds ------------------------------
    g=findgroups(runs.window,runs.visualRange_m,runs.wobbleSigma_deg);
    cells=table();
    for gi=1:max(g)
        R=runs(g==gi,:);
        row=table(R.window(1),R.visualRange_m(1),R.wobbleSigma_deg(1),height(R), ...
            'VariableNames',{'window','visualRange_m','wobbleSigma_deg','runs'});
        for f=metrics
            x=R.(f{1});
            row.([f{1} '_mean'])=mean(x); row.([f{1} '_median'])=median(x); row.([f{1} '_p95'])=p95(x);
        end
        cells=[cells;row]; %#ok<AGROW>
    end
    writetable(cells,fullfile(out,'cells.csv'));
    result=cells;

    [ec,sha]=system([git 'rev-parse HEAD']);assert(ec==0);[ec,tree]=system([git 'rev-parse "HEAD^{tree}"']);assert(ec==0);
    meta=struct('schemaVersion',1,'designID',twin.designID,'study','CP_W14_003_MANUAL_OPERATOR_SENSITIVITY', ...
        'scope','SIMULATED_INTEGRATED_TWIN_NO_HARDWARE','sourceSHA',strtrim(sha),'sourceTree',strtrim(tree), ...
        'outputProvenance','SIMULATED','approvedMeasurements',0,'fittingAuthorized',false, ...
        'hardwareApplicability','NOT_ESTABLISHED','matlabRelease',version('-release'), ...
        'seedsPerCell',seeds,'firstSeed',twin.nominal.seed,'elapsed_s',round(toc(t0)),'runs',height(runs));
    fid=fopen(fullfile(out,'experiment.json'),'w');assert(fid>0);fwrite(fid,jsonencode(meta),'char');fclose(fid);
    [ec,status]=system([git 'status --porcelain']);assert(ec==0&&isempty(strtrim(status)),status);
    fprintf('MANUAL_DONE %s (%d runs, %.0f s)\n',out,height(runs),toc(t0));
end

function v=p95(x)
    % nearest-rank 95th percentile (same rule as Week13)
    x=sort(x(~isnan(x))); if isempty(x), v=NaN; return; end
    v=x(max(1,ceil(0.95*numel(x))));
end

function result=runDigitalTwin(out,trackDir,only,design)
%RUNDIGITALTWIN Single command for the integrated digital twin (W14-TWIN-V1).
%
%   runDigitalTwin('E:\twin-out')                    synthetic scenarios only
%   runDigitalTwin('E:\twin-out','E:\...\week13-tracks')   all scenarios
%   runDigitalTwin(out,trackDir,["SYN_orbit_hold_out10"])  a subset
%   runDigitalTwin(out,trackDir,[],'week14_twin_design.json')  the frozen V1
%
% The default design is config/week14_twin_design_v7_4.json (W14-TWIN-V7.4):
% V7.3 plus one demonstration scenario with an explicit wrong-aircraft spell
% (MANUAL_B0_fast_wrongtarget). V7.3 (config/week14_twin_design_v7_3.json,
% CP TWIN 005) is V7.2 with a slower hand wobble and random wrong-aircraft
% spells for the hand operator. V7.2 is config/week14_twin_design_v7_2.json:
% V7.1 with the LiteBeam pattern floor read from its datasheet plots (17 dB)
% and queueing-delay summaries. V7.1 is config/week14_twin_design_v7_1.json:
% V7 with the LQE gate on BAD/stale only (videoController.upGate NOT_BAD).
% V7 is config/week14_twin_design_v7.json (CP TWIN 004 item 2e): V6 with
% the adaptive video rate decided from the radio's capacity report and the
% video LQE (videoController). V6 is
% config/week14_twin_design_v6.json (CP TWIN 004 item 2d): V5 with a closed
% telemetry loop (a fix arrives only if the telemetry margin at its send
% time allows it). V5 is
% config/week14_twin_design_v5.json (W14-TWIN-V5,
% CP TWIN 004 Stage 2a/2b): V4 plus a channel beyond free space on both
% links (flat-ground two-ray reflection and Rician fading, twin.channel,
% applied in week13InteractionRun). V4 is config/week14_twin_design_v4.json (W14-TWIN-V4,
% CP TWIN 004 Stage 1): the 16 V3 scenarios with three corrected inputs for
% every configuration (1 spatial stream for the Bullet AC, the Yagi pattern
% floor from its datasheet F/B ratio, keyhole pan-hold at the 80 deg tilt
% limit), applied by twinDesignOverrides. V3 (CP W14 003) = the 13 V2
% scenarios plus the old system with a modelled hand operator
% ("legacy_manual"); V2 (CP W14 002) = the eight V1 scenarios, the old
% competition system "legacy" and a 3 km stress pass. Each scenario names
% its system configuration; twinConfiguration applies it before the run.
% runDigitalTwin(out,trackDir,[],'week14_twin_design_v3.json') reproduces
% the frozen V3 pack (likewise _v2 and the V1 file).
%
% For every scenario of the design file it runs
% digitalTwinRun (telemetry -> prediction -> tracker -> both antennas ->
% telemetry margin, video capacity -> fixed/adaptive video -> LQE) and writes
% into the NEW folder `out` (outside the repository):
%   <id>_timeline.csv   0.1 s timeline, columns listed in the config
%   <id>.png            four-panel quick look (age, pointing, rates, LQE)
%   scenarios.csv       one summary row per scenario, with its story
%   experiment.json     design ID, source commit/tree, provenance labels
% Coordinates never leave trackDir: timelines hold station-relative
% angles, range and link quantities only (WEEK05_NORMALIZED_EXPORT rule).
% Same guards as the Week12/13 exports: clean committed source, exclusive
% new output folder. Everything SIMULATED; approved measurements 0.
    if nargin<2, trackDir=""; end
    if nargin<3, only=[]; end
    if nargin<4 || isempty(design), design='week14_twin_design_v7_4.json'; end
    root=fileparts(fileparts(mfilename('fullpath')));old=pwd;cl=onCleanup(@()cd(old));cd(root); %#ok<NASGU>
    out=char(java.io.File(out).getCanonicalPath());
    assert(~strcmpi(out,root)&&~startsWith(lower(out),[lower(root) filesep]),'Output must be outside the repository.');
    git=sprintf('git -c safe.directory="%s" ',root);
    % put this checkout's folders on the path first, so the guard can prove
    % every study function resolves here (works in a fresh MATLAB session)
    startupProject;addpath(fullfile(root,'experiments'));
    week06SourceGuard(root);[ec,status]=system([git 'status --porcelain']);assert(ec==0&&isempty(strtrim(status)),status);
    week06ExclusiveDirectory(out);

    % ---- frozen designs ------------------------------------------------------
    cfg=jsondecode(fileread(fullfile(root,'config','week13_interaction_design.json')));
    cfg.week12=jsondecode(fileread(fullfile(root,'config','week12_benchmark_design.json')));
    twin=jsondecode(fileread(fullfile(root,'config',design)));
    twin.lqe=jsondecode(fileread(fullfile(root,'config','week10_lqe_design.json')));
    cfg=twinDesignOverrides(cfg,twin);       % V4+: corrected inputs for every configuration
    w=cfg.timing.windowDuration_s;
    sc=twin.scenarios;
    % jsondecode returns a cell array when scenario objects differ in field
    % order; make it a struct array with one field order
    if iscell(sc), sc=cellfun(@orderfields,sc); end
    if ~isempty(only), sc=sc(ismember(string({sc.id}),string(only))); end
    if strlength(string(trackDir))==0       % no coordinate tables: synthetic only
        sc=sc(startsWith(string({sc.window}),"SYN_"));
    end
    assert(~isempty(sc),'week14:NoScenario','No scenario selected.');

    rows={}; t0=tic;
    for i=1:numel(sc)
        s=sc(i);
        [track,peak,id]=twinTrack(twin,s.window,trackDir,w);
        o=twin.nominal; o=rmfield(o,'class');
        o.predictor=string(s.predictor); o.outageDuration_s=s.outage_s;
        if ischar(s.outageStart) || isstring(s.outageStart)    % "peak": Week13 peakRate rule
            assert(string(s.outageStart)=="peak",'week14:InvalidInput','Unknown outage start rule.');
            o.outageStart_s=min(peak,w-s.outage_s);
        else
            o.outageStart_s=s.outageStart;                    % synthetic: fixed time [s]
        end
        conf="proposed"; if isfield(s,'configuration'), conf=string(s.configuration); end
        [cfgS,twinS,o]=twinConfiguration(cfg,twin,conf,o);   % legacy or proposed system
        T=digitalTwinRun(track,cfgS,twinS,o);
        writetable(T.timeline,fullfile(out,s.id+"_timeline.csv"));
        plotTwinScenario(T,s,fullfile(out,s.id+".png"));
        m=T.summary;
        rows(end+1,:)=[{string(s.id),string(s.window),string(s.predictor),s.outage_s,o.outageStart_s, ...
            id.log,id.track,id.start_s,string(s.story),conf},struct2cell(m)']; %#ok<AGROW>
        fprintf('TWIN %-26s video P95 loss %5.1f dB, below top %5.1f s, telemetry LQE bad %4.1f %%\n', ...
            s.id,m.videoPointingLossP95_dB,m.timeBelowTopModulation_s,100*m.telemetryLqeBadShare);
    end
    names=[{'scenario','window','predictor','outage_s','outageStart_s','logSha256','trackSha256', ...
        'windowStart_s','story','configuration'},fieldnames(m)'];
    result=cell2table(rows,'VariableNames',names);
    writetable(result,fullfile(out,'scenarios.csv'));
    [ec,sha]=system([git 'rev-parse HEAD']);assert(ec==0);[ec,tree]=system([git 'rev-parse "HEAD^{tree}"']);assert(ec==0);
    meta=struct('schemaVersion',1,'designID',twin.designID,'scope','SIMULATED_INTEGRATED_TWIN_NO_HARDWARE', ...
        'sourceSHA',strtrim(sha),'sourceTree',strtrim(tree),'outputProvenance','SIMULATED', ...
        'approvedMeasurements',0,'fittingAuthorized',false,'hardwareApplicability','NOT_ESTABLISHED', ...
        'matlabRelease',version('-release'),'elapsed_s',round(toc(t0)),'scenarios',height(result));
    fid=fopen(fullfile(out,'experiment.json'),'w');assert(fid>0);fwrite(fid,jsonencode(meta),'char');fclose(fid);
    [ec,status]=system([git 'status --porcelain']);assert(ec==0&&isempty(strtrim(status)),status);
    fprintf('TWIN_DONE %s (%d scenarios, %.0f s)\n',out,height(result),toc(t0));
end

function result=runTwinFloorSensitivity(out,trackDir,design,pairs)
%RUNTWINFLOORSENSITIVITY How much do the antenna pattern floors matter? (CP TWIN 004, 1b)
%
%   runTwinFloorSensitivity('E:\floor-sens','E:\...\week13-tracks')
%   runTwinFloorSensitivity(out,trackDir,'week14_twin_design_v7_2.json',[13 17;13 20;13 25;13 30])
%       V7.2: LiteBeam floor 17 (datasheet) / 20 / 25 / 30 dB, Yagi 13 dB
%
% The pattern floor (maxAtten_dB) is the deepest loss the main-lobe model
% assumedDirectionalGain can give: outside the main lobe the antenna is
% taken as "maxAtten below peak". No measured pattern exists for either
% ground antenna, so W14-TWIN-V4 uses
%   ground Yagi (900 MHz)   13 dB  DATASHEET lower bound (F/B > 13 dB, SRC-015)
%   LiteBeam 5AC (5.7 GHz)  30 dB  ASSUMED (value from its polar plot TO_BE_VERIFIED)
% This study reruns every V4 scenario with five floor pairs:
%   Yagi 13 / 20 / 30 with LiteBeam 30, and LiteBeam 15 / 20 with Yagi 13.
% Every other input is the frozen V4 value (one seed per scenario, as in the
% twin). It writes into the NEW folder `out`:
%   floor-sensitivity.csv  one row per scenario and floor pair, Week13/14 metrics
%   experiment.json        design ID, source commit/tree, provenance labels
% The old-system configurations keep their omni telemetry antenna (floor 0)
% because twinConfiguration is applied after the floors. Everything SIMULATED.
    if nargin<2, trackDir=""; end
    if nargin<3 || isempty(design), design='week14_twin_design_v4.json'; end
    if nargin<4 || isempty(pairs), pairs=[13 30; 20 30; 30 30; 13 15; 13 20]; end   % [Yagi LiteBeam] [dB]
    root=fileparts(fileparts(mfilename('fullpath')));old=pwd;cl=onCleanup(@()cd(old));cd(root); %#ok<NASGU>
    out=char(java.io.File(out).getCanonicalPath());
    assert(~strcmpi(out,root)&&~startsWith(lower(out),[lower(root) filesep]),'Output must be outside the repository.');
    git=sprintf('git -c safe.directory="%s" ',root);
    startupProject;addpath(fullfile(root,'experiments'));
    week06SourceGuard(root);[ec,status]=system([git 'status --porcelain']);assert(ec==0&&isempty(strtrim(status)),status);
    week06ExclusiveDirectory(out);

    cfg=jsondecode(fileread(fullfile(root,'config','week13_interaction_design.json')));
    cfg.week12=jsondecode(fileread(fullfile(root,'config','week12_benchmark_design.json')));
    twin=jsondecode(fileread(fullfile(root,'config',design)));
    twin.lqe=jsondecode(fileread(fullfile(root,'config','week10_lqe_design.json')));
    cfg=twinDesignOverrides(cfg,twin);
    w=cfg.timing.windowDuration_s;
    metrics={'videoPointingLossP95_dB','timeBelowTopModulation_s','timeVideoOut_s', ...
        'capacityMean_bps','droppedFixed_bits','droppedAdaptive_bits', ...
        'telemetryPointingLossP95_dB','telemetryMarginMin_dB'};
    if isfield(twin,'videoController')                      % V7+: what the adapter did, and the delay
        metrics=[metrics {'deliveredAdaptive_bits','videoDelayFixedMax_s','videoDelayAdaptiveMax_s','videoDelayAdaptiveP95_s'}];
    end

    sc=twin.scenarios; if iscell(sc), sc=cellfun(@orderfields,sc); end
    if strlength(string(trackDir))==0, sc=sc(startsWith(string({sc.window}),"SYN_")); end
    rows={}; t0=tic;
    for i=1:numel(sc)
        s=sc(i);
        [track,peak]=twinTrack(twin,s.window,trackDir,w);
        for p=1:size(pairs,1)
            c=cfg; c.telemetry.groundPattern.maxAtten_dB=pairs(p,1); c.video.groundPattern.maxAtten_dB=pairs(p,2);
            o=rmfield(twin.nominal,'class');
            o.predictor=string(s.predictor); o.outageDuration_s=s.outage_s;
            if ischar(s.outageStart) || isstring(s.outageStart), o.outageStart_s=min(peak,w-s.outage_s);
            else, o.outageStart_s=s.outageStart; end
            conf="proposed"; if isfield(s,'configuration'), conf=string(s.configuration); end
            [cS,tS,o]=twinConfiguration(c,twin,conf,o);
            T=digitalTwinRun(track,cS,tS,o);
            v=cellfun(@(f)T.summary.(f),metrics);
            rows(end+1,:)=[{string(s.id),conf,pairs(p,1),pairs(p,2), ...
                cS.telemetry.groundPattern.maxAtten_dB},num2cell(v)]; %#ok<AGROW>
        end
        fprintf('FLOOR %-26s %d pairs (%.0f s)\n',s.id,size(pairs,1),toc(t0));
    end
    result=cell2table(rows,'VariableNames',[{'scenario','configuration','yagiFloor_dB', ...
        'liteBeamFloor_dB','telemetryFloorUsed_dB'},metrics]);
    writetable(result,fullfile(out,'floor-sensitivity.csv'));

    [ec,sha]=system([git 'rev-parse HEAD']);assert(ec==0);[ec,tree]=system([git 'rev-parse "HEAD^{tree}"']);assert(ec==0);
    meta=struct('schemaVersion',1,'designID',twin.designID,'study','CP_TWIN_004_PATTERN_FLOOR_SENSITIVITY', ...
        'scope','SIMULATED_INTEGRATED_TWIN_NO_HARDWARE','sourceSHA',strtrim(sha),'sourceTree',strtrim(tree), ...
        'outputProvenance','SIMULATED','approvedMeasurements',0,'fittingAuthorized',false, ...
        'hardwareApplicability','NOT_ESTABLISHED','matlabRelease',version('-release'), ...
        'floorPairs',pairs,'elapsed_s',round(toc(t0)),'runs',height(result));
    fid=fopen(fullfile(out,'experiment.json'),'w');assert(fid>0);fwrite(fid,jsonencode(meta),'char');fclose(fid);
    [ec,status]=system([git 'status --porcelain']);assert(ec==0&&isempty(strtrim(status)),status);
    fprintf('FLOOR_DONE %s (%d runs, %.0f s)\n',out,height(result),toc(t0));
end

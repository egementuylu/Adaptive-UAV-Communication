function result=runTwinChannelSweep(out,trackDir,design,variantSet)
%RUNTWINCHANNELSWEEP When does the channel make the adaptive half act? (CP TWIN 004, 2a-2c)
%
%   runTwinChannelSweep('E:\channel-sweep','E:\...\week13-tracks')
%   runTwinChannelSweep(out,trackDir,'week14_twin_design_v6.json')  closed loop (V6)
%   runTwinChannelSweep(out,trackDir,'week14_twin_design_v7.json','controller')
%       V7 controller study (CP TWIN 004 item 2e), 11 variants at 0 and
%       +20 dB extra loss: "w12oracle_*" = the Week12 saturated-probe adapter
%       (V6 behaviour), "v7_*" (or "v7.1_*") = the design's controller, and one-at-a-time
%       changes of encoder lag (0/3 s), report noise (0/3 dB), hold-down
%       (2/10 s) and the LQE gate (off = every state treated as GOOD)
%
% Runs every scenario of W14-TWIN-V5 (config/week14_twin_design_v5.json)
% under 13 channel variants, everything else frozen:
%   "freeSpace"        channel block removed: identical to W14-TWIN-V4
%   ground_<type>_<pol> two-ray + fading, ground dry (4, 0.001 S/m),
%                      medium (15, 0.005; the V5 nominal) or wet (25, 0.02),
%                      vertical polarization; plus medium with horizontal
%   extra_<X>dB        V5 nominal channel plus an extra loss of X dB on BOTH
%                      links, X = 5 ... 40 (item 2c: a stress knob that
%                      stands for interference/blockage/feed losses the
%                      model does not have; ASSUMED, not a field value)
% and writes into the NEW folder `out`:
%   channel-sweep.csv  one row per scenario and variant: Week13/14 metrics
%                      plus how much the adaptive policy actually acted
%                      (minimum adaptive rate, time below the 3 Mbit/s target)
%   experiment.json    design ID, source commit/tree, provenance labels
% Everything SIMULATED; approved measurements 0.
    if nargin<2, trackDir=""; end
    if nargin<3 || isempty(design), design='week14_twin_design_v5.json'; end
    if nargin<4 || isempty(variantSet), variantSet="channel"; end
    variantSet=string(variantSet); assert(ismember(variantSet,["channel","controller"]),'Unknown variant set.');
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
    target=cfg.week12.inherited.target_bps;

    % ---- the variants ------------------------------------------------------
    grounds={'dry',4,0.001;'medium',15,0.005;'wet',25,0.02};
    V=struct('name',{},'channel',{},'controller',{});
    keep="keep";                                       % the design's own controller (if any)
    if variantSet=="channel"
        V(end+1)=struct('name',"freeSpace",'channel',[],'controller',keep);
        for g=1:size(grounds,1)
            c=twin.channel; c.groundReflection.epsR=grounds{g,2}; c.groundReflection.sigma_S_m=grounds{g,3};
            V(end+1)=struct('name',"ground_"+grounds{g,1}+"_V",'channel',c,'controller',keep); %#ok<AGROW>
        end
        c=twin.channel; c.telemetry.polarization='H'; c.video.polarization='H';
        V(end+1)=struct('name',"ground_medium_H",'channel',c,'controller',keep);
        for x=5:5:40
            c=twin.channel; c.telemetry.extraLoss_dB=x; c.video.extraLoss_dB=x;
            V(end+1)=struct('name',"extra_"+x+"dB",'channel',c,'controller',keep); %#ok<AGROW>
        end
    else
        assert(isfield(twin,'videoController'),'The controller study needs a V7+ design.');
        k0=twin.videoController;
        tag=lower(erase(string(twin.designID),"W14-TWIN-"));     % "v7", "v7.1": names say which controller
        for x=[0 20]
            c=twin.channel; c.telemetry.extraLoss_dB=x; c.video.extraLoss_dB=x; s=x+"dB";
            V(end+1)=struct('name',"w12oracle_"+s,'channel',c,'controller',"none"); %#ok<AGROW>
            V(end+1)=struct('name',tag+"_"+s,'channel',c,'controller',k0); %#ok<AGROW>
        end
        c=twin.channel; c.telemetry.extraLoss_dB=20; c.video.extraLoss_dB=20;
        mods={'lag0','encoderLag_s',0;'lag3','encoderLag_s',3;'noise0','capacityNoise_dB',0; ...
            'noise3','capacityNoise_dB',3;'hold2','holdDown_s',2;'hold10','holdDown_s',10};
        for i=1:size(mods,1)
            k=k0; k.(mods{i,2})=mods{i,3};
            V(end+1)=struct('name',tag+"_20dB_"+mods{i,1},'channel',c,'controller',k); %#ok<AGROW>
        end
        k=k0; k.lqeGateOff=true;
        V(end+1)=struct('name',tag+"_20dB_noGate",'channel',c,'controller',k);
    end

    metrics={'videoPointingLossP95_dB','timeBelowTopModulation_s','timeVideoOut_s','capacityMean_bps', ...
        'deliveredFixed_bits','droppedFixed_bits','deliveredAdaptive_bits','droppedAdaptive_bits', ...
        'telemetryMarginMin_dB','videoLqeBadShare','telemetryLqeBadShare','maxPositionAge_s'};
    sc=twin.scenarios; if iscell(sc), sc=cellfun(@orderfields,sc); end
    if strlength(string(trackDir))==0, sc=sc(startsWith(string({sc.window}),"SYN_")); end
    rows={}; t0=tic;
    for i=1:numel(sc)
        s=sc(i);
        [track,peak]=twinTrack(twin,s.window,trackDir,w);
        for v=1:numel(V)
            tw=twin;
            if isempty(V(v).channel)
                tw=rmfield(tw,'channel');
                tw.timeline=tw.timeline(~ismember(tw.timeline,{'telemetryChannelLoss_dB','videoChannelLoss_dB'}));
            else
                tw.channel=V(v).channel;
            end
            ctl=V(v).controller;
            if isstring(ctl) && ctl=="none", tw=rmfield(tw,'videoController');
            elseif isstruct(ctl), tw.videoController=ctl; end
            o=rmfield(twin.nominal,'class');
            o.predictor=string(s.predictor); o.outageDuration_s=s.outage_s;
            if ischar(s.outageStart) || isstring(s.outageStart), o.outageStart_s=min(peak,w-s.outage_s);
            else, o.outageStart_s=s.outageStart; end
            conf="proposed"; if isfield(s,'configuration'), conf=string(s.configuration); end
            [cS,tS,o]=twinConfiguration(cfg,tw,conf,o);
            T=digitalTwinRun(track,cS,tS,o);
            m=cellfun(@(f)T.summary.(f),metrics);
            r=T.timeline.adaptiveRate_bps; dt=[diff(T.timeline.t_s);0];
            chV=NaN; chT=NaN; lost=NaN;
            if isfield(T.summary,'telemetryFixesLostToMargin'), lost=T.summary.telemetryFixesLostToMargin; end
            if isfield(T.summary,'videoChannelLossP95_dB')
                chV=T.summary.videoChannelLossP95_dB; chT=T.summary.telemetryChannelLossP95_dB;
            end
            changes=nnz(diff(r)~=0); qMax=max(T.timeline.adaptiveQueue_bits);
            rows(end+1,:)=[{string(s.id),conf,V(v).name},num2cell(m), ...
                {chV,chT,min(r),sum(dt(r<target)),lost,changes,qMax}]; %#ok<AGROW>
        end
        fprintf('CHANNEL %-26s %d variants (%.0f s)\n',s.id,numel(V),toc(t0));
    end
    result=cell2table(rows,'VariableNames',[{'scenario','configuration','variant'},metrics, ...
        {'videoChannelLossP95_dB','telemetryChannelLossP95_dB','adaptiveRateMin_bps','timeAdaptiveBelowTarget_s', ...
        'telemetryFixesLostToMargin','adaptiveRateChanges','adaptiveQueueMax_bits'}]);
    csvName='channel-sweep.csv'; if variantSet=="controller", csvName='controller-sweep.csv'; end
    writetable(result,fullfile(out,csvName));

    [ec,sha]=system([git 'rev-parse HEAD']);assert(ec==0);[ec,tree]=system([git 'rev-parse "HEAD^{tree}"']);assert(ec==0);
    study='CP_TWIN_004_CHANNEL_SWEEP'; if variantSet=="controller", study='CP_TWIN_004_CONTROLLER_SWEEP'; end
    meta=struct('schemaVersion',1,'designID',twin.designID,'study',study, ...
        'scope','SIMULATED_INTEGRATED_TWIN_NO_HARDWARE','sourceSHA',strtrim(sha),'sourceTree',strtrim(tree), ...
        'outputProvenance','SIMULATED','approvedMeasurements',0,'fittingAuthorized',false, ...
        'hardwareApplicability','NOT_ESTABLISHED','matlabRelease',version('-release'), ...
        'variants',{cellstr([V.name])},'elapsed_s',round(toc(t0)),'runs',height(result));
    fid=fopen(fullfile(out,'experiment.json'),'w');assert(fid>0);fwrite(fid,jsonencode(meta),'char');fclose(fid);
    [ec,status]=system([git 'status --porcelain']);assert(ec==0&&isempty(strtrim(status)),status);
    fprintf('CHANNEL_DONE %s (%d runs, %.0f s)\n',out,height(result),toc(t0));
end

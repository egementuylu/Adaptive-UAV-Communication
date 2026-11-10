function exportWeek11Capacity(out)
% External exclusive export only,clean source required.
    root=fileparts(fileparts(mfilename('fullpath')));old=pwd;cl=onCleanup(@()cd(old));cd(root); %#ok<NASGU>
    out=char(java.io.File(out).getCanonicalPath());
    assert(~strcmpi(out,root)&&~startsWith(lower(out),[lower(root) filesep]));
    git=sprintf('git -c safe.directory="%s" ',root);
    week06SourceGuard(root);[ec,status]=system([git 'status --porcelain']);assert(ec==0&&isempty(strtrim(status)),status);
    week06ExclusiveDirectory(out);startupProject;addpath(fullfile(root,'experiments'));
    [a,b,c,d]=week11CapacityExperiment;
    writetable(a,fullfile(out,'observations.csv'));writetable(b,fullfile(out,'decisions.csv'));
    writetable(c,fullfile(out,'queue.csv'));writetable(d,fullfile(out,'summary.csv'));
    [ec,sha]=system([git 'rev-parse HEAD']);assert(ec==0);[ec,tree]=system([git 'rev-parse "HEAD^{tree}"']);assert(ec==0);
    meta=struct('schemaVersion',1,'designID','W11-PROBE-FIXED-QUEUE-V1','sourceSHA',strtrim(sha), ...
        'sourceTree',strtrim(tree),'inputProvenance','ASSUMED','outputProvenance','DERIVED', ...
        'approvedMeasurements',0,'fittingAuthorized',false,'hardwareApplicability','NOT_ESTABLISHED', ...
        'observationRows',height(a),'decisionRows',height(b),'queueRows',height(c),'summaryRows',height(d));
    fid=fopen(fullfile(out,'experiment.json'),'w');assert(fid>0);fwrite(fid,jsonencode(meta),'char');fclose(fid);
    [ec,status]=system([git 'status --porcelain']);assert(ec==0&&isempty(strtrim(status)),status);
end

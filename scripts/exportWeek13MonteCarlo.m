function exportWeek13MonteCarlo(out,trackDir,runsPerCell)
%EXPORTWEEK13MONTECARLO Write the W13-4 Monte Carlo evidence pack.
% Same guards as the Week12 exports: clean committed source and a new
% exclusive folder OUTSIDE the repository. trackDir holds the station-relative
% coordinate tables (never committed); only their SHA-256 enter the pack.
% Files: runs.csv, cells.csv, tracks.csv, experiment.json
    root=fileparts(fileparts(mfilename('fullpath')));old=pwd;cl=onCleanup(@()cd(old));cd(root); %#ok<NASGU>
    out=char(java.io.File(out).getCanonicalPath());
    assert(~strcmpi(out,root)&&~startsWith(lower(out),[lower(root) filesep]),'Output must be outside the repository.');
    git=sprintf('git -c safe.directory="%s" ',root);
    week06SourceGuard(root);[ec,status]=system([git 'status --porcelain']);assert(ec==0&&isempty(strtrim(status)),status);
    week06ExclusiveDirectory(out);startupProject;addpath(fullfile(root,'experiments'));
    if nargin<3, runsPerCell=[]; end
    t0=tic;
    if isempty(runsPerCell), M=week13MonteCarlo(trackDir); else, M=week13MonteCarlo(trackDir,runsPerCell); end
    elapsed=toc(t0);
    writetable(M.runs,fullfile(out,'runs.csv'));
    writetable(M.cells,fullfile(out,'cells.csv'));
    writetable(M.tracks,fullfile(out,'tracks.csv'));
    [ec,sha]=system([git 'rev-parse HEAD']);assert(ec==0);[ec,tree]=system([git 'rev-parse "HEAD^{tree}"']);assert(ec==0);
    meta=struct('schemaVersion',1,'designID','W13-INTERACTION-V1','changeProposal','CP W13 001', ...
        'scope','SIMULATED_INTERACTION_STUDY_NO_HARDWARE', ...
        'sourceSHA',strtrim(sha),'sourceTree',strtrim(tree),'outputProvenance','SIMULATED', ...
        'approvedMeasurements',0,'fittingAuthorized',false,'hardwareApplicability','NOT_ESTABLISHED', ...
        'matlabRelease',version('-release'),'elapsed_s',round(elapsed), ...
        'runRows',height(M.runs),'cellRows',height(M.cells),'runsPerCell',max(M.runs.run));
    fid=fopen(fullfile(out,'experiment.json'),'w');assert(fid>0);fwrite(fid,jsonencode(meta),'char');fclose(fid);
    [ec,status]=system([git 'status --porcelain']);assert(ec==0&&isempty(strtrim(status)),status);
    fprintf('EXPORT_DONE %s (%d runs, %.0f s)\n',out,height(M.runs),elapsed);
end

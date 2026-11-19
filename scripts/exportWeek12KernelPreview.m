function exportWeek12KernelPreview(out)
%EXPORTWEEK12KERNELPREVIEW Write the W12-3 kernel-level preview pack.
% External exclusive export only, clean source required (same guards as
% exportWeek11Capacity). OUT must be a new folder outside the repository;
% copy it into evidence/ only after the Python audit passes.
% Scope: kernel-level replay of the precommitted cases, NOT the W12-4 result.
    root=fileparts(fileparts(mfilename('fullpath')));old=pwd;cl=onCleanup(@()cd(old));cd(root); %#ok<NASGU>
    out=char(java.io.File(out).getCanonicalPath());
    assert(~strcmpi(out,root)&&~startsWith(lower(out),[lower(root) filesep]),'Output must be outside the repository.');
    git=sprintf('git -c safe.directory="%s" ',root);
    week06SourceGuard(root);[ec,status]=system([git 'status --porcelain']);assert(ec==0&&isempty(strtrim(status)),status);
    week06ExclusiveDirectory(out);startupProject;addpath(fullfile(root,'experiments'));
    [t,p,d]=week12KernelPreview;
    writetable(t,fullfile(out,'truth.csv'));writetable(p,fullfile(out,'probes.csv'));
    writetable(d,fullfile(out,'decisions.csv'));
    [ec,sha]=system([git 'rev-parse HEAD']);assert(ec==0);[ec,tree]=system([git 'rev-parse "HEAD^{tree}"']);assert(ec==0);
    meta=struct('schemaVersion',1,'designID','W12-KERNEL-PREVIEW-V1', ...
        'benchmarkDesignID','W12-BENCHMARK-PRECOMMIT-V1','scope','KERNEL_LEVEL_PREVIEW_NO_ADAPTER_NOT_W12_4', ...
        'sourceSHA',strtrim(sha),'sourceTree',strtrim(tree),'inputProvenance','ASSUMED','outputProvenance','DERIVED', ...
        'approvedMeasurements',0,'fittingAuthorized',false,'hardwareApplicability','NOT_ESTABLISHED', ...
        'truthRows',height(t),'probeRows',height(p),'decisionRows',height(d));
    fid=fopen(fullfile(out,'experiment.json'),'w');assert(fid>0);fwrite(fid,jsonencode(meta),'char');fclose(fid);
    [ec,status]=system([git 'status --porcelain']);assert(ec==0&&isempty(strtrim(status)),status);
end

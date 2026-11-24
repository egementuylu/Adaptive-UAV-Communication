function exportWeek12Benchmark(out)
%EXPORTWEEK12BENCHMARK Write the W12-4 fixed-vs-adaptive evidence pack.
% Same guards as exportWeek12KernelPreview: clean committed source, new
% exclusive folder OUTSIDE the repository; copy into evidence/ only after the
% independent Python audit (scripts/week12_benchmark_audit.py) passes.
% Files: events.csv, segments.csv, summary.csv, convergence.csv,
%        convergence_verdict.csv, experiment.json
    root=fileparts(fileparts(mfilename('fullpath')));old=pwd;cl=onCleanup(@()cd(old));cd(root); %#ok<NASGU>
    out=char(java.io.File(out).getCanonicalPath());
    assert(~strcmpi(out,root)&&~startsWith(lower(out),[lower(root) filesep]),'Output must be outside the repository.');
    git=sprintf('git -c safe.directory="%s" ',root);
    week06SourceGuard(root);[ec,status]=system([git 'status --porcelain']);assert(ec==0&&isempty(strtrim(status)),status);
    week06ExclusiveDirectory(out);startupProject;addpath(fullfile(root,'experiments'));
    R=week12FixedVsAdaptive;
    writetable(R.events,fullfile(out,'events.csv'));
    writetable(R.segments,fullfile(out,'segments.csv'));
    writetable(R.summary,fullfile(out,'summary.csv'));
    writetable(R.convergence,fullfile(out,'convergence.csv'));
    writetable(R.convergenceVerdict,fullfile(out,'convergence_verdict.csv'));
    [ec,sha]=system([git 'rev-parse HEAD']);assert(ec==0);[ec,tree]=system([git 'rev-parse "HEAD^{tree}"']);assert(ec==0);
    meta=struct('schemaVersion',1,'designID','W12-4-FIXED-VS-ADAPTIVE-V1', ...
        'benchmarkDesignID','W12-BENCHMARK-PRECOMMIT-V1','adapterDesignID','W12-ADAPTER-V1', ...
        'scope','SYNTHETIC_SERVICE_PROXY_NO_QOE', ...
        'sourceSHA',strtrim(sha),'sourceTree',strtrim(tree),'inputProvenance','ASSUMED','outputProvenance','DERIVED', ...
        'approvedMeasurements',0,'fittingAuthorized',false,'hardwareApplicability','NOT_ESTABLISHED', ...
        'matlabRelease',version('-release'), ...
        'eventRows',height(R.events),'segmentRows',height(R.segments),'summaryRows',height(R.summary), ...
        'convergenceRows',height(R.convergence),'convergedPairs',sum(R.convergenceVerdict.verdict=="CONVERGED"));
    fid=fopen(fullfile(out,'experiment.json'),'w');assert(fid>0);fwrite(fid,jsonencode(meta),'char');fclose(fid);
    [ec,status]=system([git 'status --porcelain']);assert(ec==0&&isempty(strtrim(status)),status);
    fprintf('EXPORT_DONE %s\n',out);
end

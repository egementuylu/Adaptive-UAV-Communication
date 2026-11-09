function export_week08_tracker(outDir)
%EXPORT_WEEK08_TRACKER Exclusive external export from clean tracked sources.
    root=char(java.io.File(fileparts(fileparts(mfilename('fullpath')))).getCanonicalPath());
    outDir=char(java.io.File(outDir).getCanonicalPath());
    if strcmpi(root,outDir) || startsWith(lower(outDir),[lower(root) filesep])
        error('week08:InsideCheckout','External destination required.');
    end
    if isfile(outDir)||isfolder(outDir), error('week08:ExistingOutput','Destination exists.'); end
    old=pwd; c=onCleanup(@()cd(old)); cd(root); %#ok<NASGU>
    git=sprintf('git -c safe.directory="%s" ',root);
    [ec,s]=system([git 'status --porcelain --untracked-files=all']);
    assert(ec==0 && isempty(strtrim(s)),'Clean source required');
    [ec,sha]=system([git 'rev-parse HEAD']); assert(ec==0);
    [ec,tree]=system([git 'rev-parse "HEAD^{tree}"']); assert(ec==0);
    addpath(fullfile(root,'experiments'));
    % Bootstrap must resolve inside tracked source before it is executed.
    checkSources(root,git,{'startupProject','week06ExclusiveDirectory','week06SourceGuard'});
    startupProject; week06SourceGuard(root);
    checkSources(root,git,{'export_week08_tracker','week08TrackerExperiment', ...
        'initializeScalarPlay','advanceScalarPlay','simulateCommonTrackerLinks', ...
        'advanceCommonTracker','assumedDirectionalGain','freeSpaceLinkBudget','freeSpacePathLoss'});
    [scalar,rows]=week08TrackerExperiment();
    week06ExclusiveDirectory(outDir);
    writetable(scalar,fullfile(outDir,'scalar.csv'));
    writetable(rows,fullfile(outDir,'tracker.csv'));
    meta=struct('schemaVersion',1,'designID','W8-TRACKER-PLAY-V1', ...
        'scalarDesignID','W8-SCALAR-PLAY-V1','sourceSHA',strtrim(sha),'sourceTree',strtrim(tree), ...
        'matlabVersion',version,'scalarRows',height(scalar),'trackerRows',height(rows), ...
        'inputProvenance','ASSUMED','outputProvenance','DERIVED', ...
        'fittingAuthorized',false,'approvedMeasurements',0,'hardwareApplicability','NOT_ESTABLISHED');
    fid=fopen(fullfile(outDir,'experiment.json'),'w'); assert(fid>=0);
    f=onCleanup(@()fclose(fid)); %#ok<NASGU>
    fprintf(fid,'%s\n',jsonencode(meta,PrettyPrint=true));
    [ec,s]=system([git 'status --porcelain --untracked-files=all']);
    assert(ec==0 && isempty(strtrim(s)),'Checkout changed');
end
function checkSources(root,git,names)
    for name=names
        found=which(name{1},'-all'); if ischar(found), found=cellstr(found); end
        assert(numel(found)==1,'Function missing or shadowed: %s',name{1});
        p=char(java.io.File(found{1}).getCanonicalPath());
        assert(startsWith(lower(p),[lower(root) filesep]),'External source');
        [ec,~]=system([git 'ls-files --error-unmatch "' p(numel(root)+2:end) '"']);
        assert(ec==0,'Untracked source');
    end
end

function export_week07_orientation(outDir)
% Clean-source external export; no fitting or hardware applicability.
    root=char(java.io.File(fileparts(fileparts(mfilename('fullpath')))).getCanonicalPath());
    outDir=char(java.io.File(outDir).getCanonicalPath());
    if strcmpi(root,outDir) || startsWith(lower(outDir),[lower(root) filesep])
        error('week07:InsideCheckout','External destination required.');
    end
    if isfile(outDir)||isfolder(outDir)
        error('week07:ExistingOutput','Destination already exists.');
    end
    old=pwd; c=onCleanup(@()cd(old)); cd(root); %#ok<NASGU>
    git=sprintf('git -c safe.directory="%s" ',root);
    [ec,s]=system([git 'status --porcelain --untracked-files=all']);
    assert(ec==0 && isempty(strtrim(s)),'Clean source required');
    [ec,sha]=system([git 'rev-parse HEAD']); assert(ec==0);
    addpath(fullfile(root,'experiments'));
    for name={'startupProject','week07StaticOrientation','assumedDirectionalGain','week06ExclusiveDirectory'}
        found=which(name{1});
        assert(startsWith(lower(found),[lower(root) filesep]),'External function shadow');
        [ec,~]=system([git 'ls-files --error-unmatch "' found(numel(root)+2:end) '"']);
        assert(ec==0,'Function must be tracked');
    end
    startupProject;
    rows=week07StaticOrientation();
    week06ExclusiveDirectory(outDir);
    writetable(rows,fullfile(outDir,'orientation.csv'));
    meta=struct('schemaVersion',1,'designID','W7-STATIC-ORIENTATION-V1', ...
        'sourceSHA',strtrim(sha),'matlabVersion',version,'rowCount',height(rows), ...
        'inputProvenance','ASSUMED','outputProvenance','DERIVED', ...
        'fittingAuthorized',false,'approvedMeasurements',0, ...
        'hardwareApplicability','NOT_ESTABLISHED');
    fid=fopen(fullfile(outDir,'experiment.json'),'w'); assert(fid>=0);
    f=onCleanup(@()fclose(fid)); %#ok<NASGU>
    fprintf(fid,'%s\n',jsonencode(meta,PrettyPrint=true));
    [ec,s]=system([git 'status --porcelain --untracked-files=all']);
    assert(ec==0 && isempty(strtrim(s)),'Checkout changed');
end

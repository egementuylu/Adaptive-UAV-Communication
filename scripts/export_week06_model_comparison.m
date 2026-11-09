function export_week06_model_comparison(outDir)
%EXPORT_WEEK06_MODEL_COMPARISON Clean-source reproducible synthetic CSV package.
    root=fileparts(fileparts(mfilename('fullpath')));
    outDir=char(java.io.File(outDir).getCanonicalPath());
    root=char(java.io.File(root).getCanonicalPath());
    if strcmpi(outDir,root) || startsWith(lower(outDir),[lower(root) filesep])
        error('experiment:OutputInsideCheckout','External output directory required.');
    end
    if isfile(outDir) || isfolder(outDir)
        error('experiment:ExistingOutput','Refuse existing output.');
    end
    old=pwd; cleanup=onCleanup(@()cd(old)); cd(root); %#ok<NASGU>
    git=sprintf('git -c safe.directory="%s" ',root);
    [ec,state]=system([git 'status --porcelain --untracked-files=all']);
    assert(ec==0 && isempty(strtrim(state)),'Clean source required');
    [ec,sha]=system([git 'rev-parse HEAD']); assert(ec==0);
    startupProject; addpath(fullfile(root,'experiments'));
    week06SourceGuard(root);
    design=week06StudyDesign();
    design.seeds=design.comparisonSeeds; design.designId=design.comparisonDesignId;
    [samples,summary]=week06ModelComparison(design);
    week06ExclusiveDirectory(outDir); writetable(samples,fullfile(outDir,'samples.csv'));
    writetable(summary,fullfile(outDir,'metrics.csv'));
    meta=struct('schemaVersion',2,'testedSourceSHA',strtrim(sha),'matlabVersion',version, ...
        'designRef',design.designId,'design',design,'inputProvenance','ASSUMED', ...
        'parameterProvenance','FITTED','outputProvenance','DERIVED', ...
        'independence','NOT_ESTABLISHED','fittingAuthorized',false, ...
        'approvedMeasurements',0,'modelApproval','PENDING','week6','ACTIVE/PENDING');
    fid=fopen(fullfile(outDir,'experiment.json'),'w'); assert(fid>=0);
    closer=onCleanup(@()fclose(fid)); fprintf(fid,'%s\n',jsonencode(meta,PrettyPrint=true)); %#ok<NASGU>
    [ec,state]=system([git 'status --porcelain --untracked-files=all']);
    assert(ec==0 && isempty(strtrim(state)),'Checkout changed');
    fprintf('EXPERIMENT_COMPLETE: %d samples, %d metric rows\n',height(samples),height(summary));
end

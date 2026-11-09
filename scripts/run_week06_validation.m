function run_week06_validation(outDir)
% Full scientific regression from a clean isolated checkout, external outputs.
    root=fileparts(fileparts(mfilename('fullpath')));
    outDir=char(java.io.File(outDir).getCanonicalPath());
    root=char(java.io.File(root).getCanonicalPath());
    if strcmpi(outDir,root) || startsWith(lower(outDir),[lower(root) filesep])
        error('week06:OutputInsideCheckout','Output must be outside checkout.');
    end
    if isfolder(outDir) || isfile(outDir)
        error('week06:ExistingOutput','Refuse existing output.');
    end
    old=pwd; c=onCleanup(@()cd(old)); cd(root); %#ok<NASGU>
    git=sprintf('git -c safe.directory="%s" ',root);
    [ec,state]=system([git 'status --porcelain --untracked-files=all']);
    assert(ec==0 && isempty(strtrim(state)),'Clean checkout required');
    week06ExclusiveDirectory(outDir); diary(fullfile(outDir,'matlab.log'));
    d=onCleanup(@()diary('off')); %#ok<NASGU>
    disp(version); fprintf('Release: %s\nArchitecture: %s\n',version('-release'),computer);
    [ec,sha]=system([git 'rev-parse HEAD']); assert(ec==0); fprintf('TESTED_SHA=%s',sha);
    startupProject; addpath(fullfile(root,'experiments')); week06SourceGuard(root);
    r=runtests('tests','IncludeSubfolders',true);
    t=table(string({r.Name})',[r.Passed]',[r.Failed]',[r.Incomplete]', ...
        'VariableNames',{'Name','Passed','Failed','Incomplete'});
    writetable(t,fullfile(outDir,'test-results.csv')); assertSuccess(r);
    [ec,state]=system([git 'status --porcelain --untracked-files=all']);
    assert(ec==0 && isempty(strtrim(state)),'Checkout changed');
    fprintf('COMPLETE: %d PASS; Week6 ACTIVE/PENDING; measured fitting BLOCKED.\n',numel(r));
end

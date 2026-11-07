function run_week05_validation(outDir)
% Run only from a clean isolated checkout; outputs outside checkout.
    if isfolder(outDir),error('week05:ExistingOutput','Refuse existing output.');end
    mkdir(outDir);diary(fullfile(outDir,'matlab.log'));c=onCleanup(@()diary('off')); %#ok<NASGU>
    disp(version);fprintf('Release: %s\nArchitecture: %s\n',version('-release'),computer);
    git=sprintf('git -c safe.directory="%s" ',pwd);
    [ec,sha]=system([git 'rev-parse HEAD']);assert(ec==0);fprintf('TESTED_SHA=%s',sha);
    [ec,state]=system([git 'status --porcelain --untracked-files=all']);assert(ec==0 && isempty(strtrim(state)),'Clean checkout required');
    startupProject;
    r=runtests('tests','IncludeSubfolders',true);
    t=table(string({r.Name})',[r.Passed]',[r.Failed]',[r.Incomplete]', ...
        'VariableNames',{'Name','Passed','Failed','Incomplete'});
    writetable(t,fullfile(outDir,'test-results.csv'));assertSuccess(r);
    [ec,state]=system([git 'status --porcelain --untracked-files=all']);assert(ec==0 && isempty(strtrim(state)),'Checkout changed');
    fprintf('COMPLETE: %d PASS, no failed/incomplete. Week5 PENDING; CP-L1-002 OPEN.\n',numel(r));
end

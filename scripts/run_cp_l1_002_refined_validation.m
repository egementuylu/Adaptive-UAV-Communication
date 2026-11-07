function run_cp_l1_002_refined_validation(outDir)
% Run from checkout root. New evidence directory only; errors propagate.
    if isfolder(outDir),error('review:ExistingOutput','Refuse to overwrite evidence.');end
    mkdir(outDir);
    root=pwd; outDir=char(java.io.File(outDir).getCanonicalPath());
    diary(fullfile(outDir,'matlab.log')); cleanup=onCleanup(@()diary('off'));
    fprintf('UTC: %s\n',string(datetime('now','TimeZone','UTC')));
    disp(version);
    [status,sha]=system(sprintf('git -c safe.directory="%s" rev-parse HEAD',root));disp(sha);assert(status==0);
    [status,dirty]=system(sprintf('git -c safe.directory="%s" status --porcelain --untracked-files=all',root));disp(dirty);assert(status==0);
    fprintf('CHECKOUT STATUS (including runner output directory must be outside checkout):\n%s\n',dirty);
    assert(isempty(strtrim(dirty)),'review:DirtyCheckout','Use a clean checkout and external output directory.');
    startupProject;
    files={'tests/unit/test_rf_baseline.m','tests/integration/test_geo_rf_slice.m', ...
        'tests/unit/test_shared_tracker.m','tests/integration/test_shared_tracker_links.m', ...
        'tests/integration/test_cp_l1_002_overhead.m', ...
        'tests/integration/test_cp_l1_002_metric_envelope.m','tests/integration/test_refined_convergence.m'};
    r=runtests(files);
    T=table(string({r.Name})',[r.Passed]',[r.Failed]',[r.Incomplete]', ...
        'VariableNames',{'Name','Passed','Failed','Incomplete'});
    writetable(T,fullfile(outDir,'test-results.csv'));assertSuccess(r);
    set(groot,'DefaultFigureVisible','off');
    run(fullfile(root,'experiments','demo_cp_l1_002_phases_envelope.m'));
    writetable(phaseEnvelopeTable,fullfile(outDir,'24-scenarios.csv'));
    run(fullfile(root,'experiments','demo_cp_l1_002_resolution_sensitivity.m'));
    writetable(sensitivityTable,fullfile(outDir,'96-sensitivity.csv'));
    writetable(sensitivityAssessmentTable,fullfile(outDir,'sensitivity-assessment.csv'));
    addpath(fullfile(root,'experiments'));
    runRefinedConvergence(outDir);
    [status,postDirty]=system(sprintf('git -c safe.directory="%s" status --porcelain --untracked-files=all',root));
    fprintf('POST-RUN GIT STATUS (BEGIN)\n%s\nPOST-RUN GIT STATUS (END)\n',postDirty);
    assert(status==0 && isempty(strtrim(postDirty)), ...
        'review:DirtyAfterRun','Checkout changed during validation.');
    fprintf('COMPLETE: %d tests; 24 summary + 96 sensitivity cases. POLICY OPEN.\n',numel(r));
end


function run_week04_matlab
    evidence = fileparts(mfilename('fullpath'));
    cd(fullfile(evidence, '..', '..', '..', '..'));
    [status, commit] = system('git rev-parse HEAD');
    assert(status == 0, 'Cannot identify tested commit.');
    fprintf('Commit: %sMATLAB: %s (%s)\n', commit, version, computer);
    assert(strcmp(version('-release'), '2024b'), 'MATLAB R2024b required.');
    startupProject
    files = {
        'tests/unit/test_rf_baseline.m'
        'tests/integration/test_geo_rf_slice.m'
        'tests/unit/test_shared_tracker.m'
        'tests/integration/test_shared_tracker_links.m'
    };
    failed = false;
    for k = 1:numel(files)
        fprintf('\n=== %s ===\n', files{k});
        try
            results = runtests(files{k});
            disp(table(results));
            fprintf('TOTAL %d PASSED %d FAILED %d INCOMPLETE %d\n', ...
                numel(results), nnz([results.Passed]), nnz([results.Failed]), ...
                nnz([results.Incomplete]));
            failed = failed || isempty(results) || ~all([results.Passed]);
        catch ex
            fprintf(2, '%s\n', getReport(ex, 'extended', 'hyperlinks', 'off'));
            failed = true;
        end
    end
    demos = {'experiments/demo_week04_l0.m', 'experiments/demo_shared_tracker_l1.m'};
    set(groot, 'DefaultFigureVisible', 'off');
    for k = 1:numel(demos)
        fprintf('\n=== %s ===\n', demos{k});
        try
            runDemo(demos{k});
            if k == 2
                fig = findall(groot, 'Type', 'figure', 'Name', ...
                    'Synthetic common tracker - local-frame 3D model');
                assert(isscalar(fig), 'Expected one tracker figure.');
                exportgraphics(fig, fullfile(evidence, '2026-11-06_l1_demo.png'), 'Resolution', 150);
            end
            fprintf('DEMO COMPLETED\n');
        catch ex
            fprintf(2, '%s\n', getReport(ex, 'extended', 'hyperlinks', 'off'));
            failed = true;
        end
    end
    assert(~failed, 'Week04:VerificationFailed', 'At least one test or demo did not complete successfully.');
end

function runDemo(scriptPath)
    % Scripts can assign their own loop variables in the caller workspace.
    run(scriptPath);
end

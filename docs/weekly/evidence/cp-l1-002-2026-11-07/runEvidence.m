function runEvidence
root = fileparts(fileparts(fileparts(fileparts(fileparts(mfilename('fullpath'))))));
cd(root);
evidence = fileparts(mfilename('fullpath'));
diary(fullfile(evidence,'matlab-diary.txt'));
cleanup = onCleanup(@()diary('off'));
fprintf('MATLAB: %s\nRelease: %s\nRoot: %s\n',version,version('-release'),matlabroot);
ver;
system('git rev-parse HEAD');
startupProject;
files = {'tests/unit/test_rf_baseline.m', ...
    'tests/integration/test_geo_rf_slice.m', ...
    'tests/unit/test_shared_tracker.m', ...
    'tests/integration/test_shared_tracker_links.m', ...
    'tests/integration/test_cp_l1_002_overhead.m'};
allResults = [];
for k=1:numel(files)
    r = runtests(files{k});
    fprintf('SUITE %s TOTAL=%d PASS=%d FAIL=%d INCOMPLETE=%d\n', ...
        files{k},numel(r),sum([r.Passed]),sum([r.Failed]),sum([r.Incomplete]));
    allResults = [allResults r]; %#ok<AGROW>
end
writetable(table(allResults),fullfile(evidence,'test-results.csv'));
save(fullfile(evidence,'test-results.mat'),'allResults');
fprintf('ALL TOTAL=%d PASS=%d FAIL=%d INCOMPLETE=%d\n', ...
    numel(allResults),sum([allResults.Passed]),sum([allResults.Failed]),sum([allResults.Incomplete]));
try
    run('experiments/demo_cp_l1_002_overhead.m');
    writetable(T,fullfile(evidence,'demo-diagnostics.csv'));
    save(fullfile(evidence,'demo-workspace.mat'),'T','cfg','result','metric');
    figs=findall(groot,'Type','figure');
    for k=1:numel(figs)
        set(figs(k),'Position',[100 100 1200 900]);
        exportgraphics(figs(k),fullfile(evidence,sprintf('demo-%d.png',k)),'Resolution',150);
        savefig(figs(k),fullfile(evidence,sprintf('demo-%d.fig',k)));
    end
    fprintf('DEMO PASS\n');
catch err
    fprintf(2,'%s\n',getReport(err,'extended','hyperlinks','off'));
    rethrow(err);
end
assertSuccess(allResults);
end

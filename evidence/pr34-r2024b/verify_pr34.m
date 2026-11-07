root=fileparts(mfilename('fullpath')); cd(root);
out=fullfile(root,'evidence','pr34-r2024b'); if ~isfolder(out),mkdir(out);end
diary(fullfile(out,'matlab-full.log')); diary on
[~,sha]=system('git rev-parse HEAD'); fprintf('Tested SHA: %s\n',strtrim(sha));
disp(datetime('now','TimeZone','UTC')); disp(version); disp(struct2table(ver));
startupProject
files={'tests/unit/test_rf_baseline.m','tests/integration/test_geo_rf_slice.m', ...
'tests/unit/test_shared_tracker.m','tests/integration/test_shared_tracker_links.m', ...
'tests/integration/test_cp_l1_002_overhead.m','tests/integration/test_cp_l1_002_metric_envelope.m'};
suite=testsuite(files{1});
for i=2:numel(files),suite=[suite testsuite(files{i})];end
runner=matlab.unittest.TestRunner.withTextOutput('OutputDetail',matlab.unittest.Verbosity.Detailed);
runner.addPlugin(matlab.unittest.plugins.DiagnosticsRecordingPlugin);
results=runner.run(suite);
save(fullfile(out,'test-results.mat'),'results');
T=table(string({results.Name})',[results.Passed]',[results.Failed]',[results.Incomplete]',[results.Duration]', ...
'VariableNames',{'Name','Passed','Failed','Incomplete','Duration_s'});
writetable(T,fullfile(out,'test-results.csv')); disp(T);
fprintf('TOTAL %d PASS %d FAIL %d INCOMPLETE %d\n',numel(results),sum([results.Passed]),sum([results.Failed]),sum([results.Incomplete]));
set(groot,'DefaultFigureVisible','off');
try
run(fullfile(root,'experiments','demo_cp_l1_002_phases_envelope.m'));
writetable(phaseEnvelopeTable,fullfile(out,'24-scenarios.csv'));
figure('Name','24 ASSUMED synthetic cases - policy OPEN');
tiledlayout(2,2); nexttile; plot(phaseEnvelopeTable.acqVideoP95_dB,'o-');hold on;plot(phaseEnvelopeTable.overheadVideoP95_dB,'s-');ylabel('Video P95 [dB]');legend('Acquisition','Zenith');grid on;
nexttile;plot(phaseEnvelopeTable.overheadAngleP95_deg,'o-');ylabel('Uncapped 3D P95 [deg]');grid on;
nexttile;plot(phaseEnvelopeTable.panTravelEstimate_deg,'o-');hold on;plot(phaseEnvelopeTable.panNetEstimate_deg,'s-');legend('Absolute travel','Net travel');ylabel('Estimated pan [deg]');xlabel('Scenario row');grid on;
nexttile;plot(phaseEnvelopeTable.maxLosRateDemand_deg_s,'o-');yline(v.mechanicalEnvelope.panRate_deg_s,'--');ylabel('Finite LOS azimuth rate [deg/s]');xlabel('Scenario row; zero at zenith is incomplete');grid on;
run(fullfile(root,'collect_phases.m'));
figs=findall(groot,'Type','figure');
for j=1:numel(figs),savefig(figs(j),fullfile(out,sprintf('demo-%d.fig',j)));exportgraphics(figs(j),fullfile(out,sprintf('demo-%d.png',j)),'Resolution',160);end
catch ME
disp(getReport(ME,'extended','hyperlinks','off'));
end
diary off


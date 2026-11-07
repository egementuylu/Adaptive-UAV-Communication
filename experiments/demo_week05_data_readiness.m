% Audit declarations only; no raw-data decoding, calibration or model fitting.
startupProject;
root=fileparts(fileparts(mfilename('fullpath')));
m=jsondecode(fileread(fullfile(root,'config','week05_data_readiness.json')));
readiness=assessPropagationDataReadiness(m);
disp(readiness.declarations);disp(readiness.blockers);
fprintf('STATUS=%s; fittingAuthorized=%d\n',readiness.status,readiness.fittingAuthorized);

% Audit declarations only; no raw-data decoding, calibration or model fitting.
root=fileparts(fileparts(mfilename('fullpath')));
% run() executes scripts from their own folder; resolve project root explicitly.
addpath(root);startupProject;
m=jsondecode(fileread(fullfile(root,'config','week05_data_readiness.json')));
readiness=assessPropagationDataReadiness(m);
disp(readiness.declarations);disp(readiness.blockers);
fprintf('STATUS=%s; fittingAuthorized=%d\n',readiness.status,readiness.fittingAuthorized);

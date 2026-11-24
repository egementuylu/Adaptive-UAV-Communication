function run_full_validation(outDir)
%RUN_FULL_VALIDATION Week-independent entry point for the full MATLAB suite.
% Same behaviour as run_week06_validation (kept for the archived evidence
% that cites it): clean checkout required, every test under tests/ runs,
% matlab.log and test-results.csv are written to a NEW folder outside the
% checkout. Usage: addpath('scripts'); run_full_validation('C:\out\new-dir')
    run_week06_validation(outDir);
end

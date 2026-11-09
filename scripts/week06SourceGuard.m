function week06SourceGuard(root)
% Fail on ignored MATLAB source and externally resolved study functions.
    git=sprintf('git -c safe.directory="%s" ',root);
    [ec,ignored]=system([git 'ls-files --others --ignored --exclude-standard -- "*.m"']);
    assert(ec==0 && isempty(strtrim(ignored)),'Ignored MATLAB sources are not permitted.');
    names={'startupProject','comparePropagationCandidates','freeSpacePathLoss','evaluateSyntheticHoldout','fitSyntheticCloseIn', ...
        'fitSyntheticFloatingIntercept','week06SyntheticExperiment','week06RobustnessStudy', ...
        'week06ModelComparison','week06StudyDesign','week06CalibrationDiagnostics', ...
        'initializeScalarPlay','advanceScalarPlay','advanceCommonTracker', ...
        'simulateCommonTrackerLinks','assumedDirectionalGain','week08TrackerExperiment'};
    for name=names
        matches=which(name{1},'-all');
        if ischar(matches), matches=cellstr(matches); end
        assert(numel(matches)==1,'Study function missing or shadowed: %s',name{1});
        resolved=char(java.io.File(matches{1}).getCanonicalPath());
        assert(startsWith(lower(resolved),[lower(root) filesep]),'External study function: %s',name{1});
    end
end

function [samples,results]=week06ModelComparison(design)
% Predeclared fixed vs floating comparison; fresh seeds 101:120, no winner.
    if nargin==0
        root=fileparts(fileparts(mfilename('fullpath')));
        design=jsondecode(fileread(fullfile(root,'config','week06_robustness_design.json')));
        design.seeds=design.comparisonSeeds; design.designId=design.comparisonDesignId;
    end
    [design,~,~,~]=week06StudyDesign(design);
    [samples,fixed]=week06RobustnessStudy(design);
    samples.floatingPrediction_dB=nan(height(samples),1); results=table();
    samples.floatingDiagnosticPrediction_dB=nan(height(samples),1);
    for i=1:height(fixed)
        f=fixed(i,:); mask=samples.datasetId==f.datasetId; rows=samples(mask,:);
        linkIndex=find(string(design.linkIds)==f.linkId); frequency=design.frequencies_Hz(linkIndex);
        a=struct('linkId',char(f.linkId),'frequency_Hz',frequency,'frequency_provenance','ASSUMED', ...
            'distance_m',rows.distance_m,'txHeight_m',2,'rxHeight_m',2, ...
            'environment','ideal-unobstructed','los',true,'provenance','ASSUMED');
        s=struct('datasetId',char(f.datasetId),'linkId',char(f.linkId),'provenance','ASSUMED', ...
            'responseUnit','dB','predictionRef',[char(f.datasetId) ':predeclared-comparison'], ...
            'partitionRef',[design.designId ':frozen-blocks'], ...
            'sampleId',string(rows.time_s),'blockId',rows.blockId,'role',rows.role, ...
            'distance_m',rows.distance_m,'observed_dB',rows.observed_dB);
        status="FIT_OK"; n=NaN; offset=NaN; calError=NaN; holdError=NaN; bias=NaN; sensitivity=NaN;
        try
            r=fitSyntheticFloatingIntercept(s,a,design.referenceDistance_m);
            samples.floatingPrediction_dB(mask)=r.predicted_dB;
            n=r.exponent; offset=r.interceptOffsetFromFSPL_dB;
            calError=r.metrics.calibration.rmse_dB; holdError=r.metrics.holdout.rmse_dB;
            bias=r.metrics.holdout.bias_dB; sensitivity=max(r.predictionSensitivity(rows.role=="HOLDOUT"));
        catch err
            if ~any(strcmp(err.identifier,{'floating:Exponent','floating:Identifiability'})), rethrow(err); end
            status=string(err.identifier);
        end
        diag=week06CalibrationDiagnostics(rows.distance_m,rows.observed_dB,rows.role,frequency,design.referenceDistance_m);
        samples.floatingDiagnosticPrediction_dB(mask)=diag.floatingDiagnosticPrediction_dB;
        result=table(f.datasetId,f.linkId,f.caseId,f.seed,f.status,f.exponent, ...
            f.calibrationRMSE_dB,f.holdoutRMSE_dB,status,n,offset,calError,holdError,bias,sensitivity, ...
            f.fsplHoldoutRMSE_dB,'VariableNames',{'datasetId','linkId','caseId','seed', ...
            'fixedStatus','fixedExponent','fixedCalRMSE_dB','fixedHoldoutRMSE_dB', ...
            'floatingStatus','floatingExponent','floatingOffset_dB','floatingCalRMSE_dB', ...
            'floatingHoldoutRMSE_dB','floatingHoldoutBias_dB','floatingMaxHoldoutSensitivity', ...
            'fsplHoldoutRMSE_dB'});
        result.fixedUnconstrainedExponent=diag.fixedUnconstrainedExponent;
        result.floatingUnconstrainedExponent=diag.floatingUnconstrainedExponent;
        result.floatingUnconstrainedOffset_dB=diag.floatingUnconstrainedOffset_dB;
        result.fixedSlopeSensitivity=diag.fixedSlopeSensitivity;
        result.floatingSlopeSensitivity=diag.floatingSlopeSensitivity;
        result.fixedMaxHoldoutSensitivity=diag.fixedMaxHoldoutSensitivity;
        result.floatingDiagnosticMaxHoldoutSensitivity=diag.floatingMaxHoldoutSensitivity;
        results=[results;result]; %#ok<AGROW>
    end
end

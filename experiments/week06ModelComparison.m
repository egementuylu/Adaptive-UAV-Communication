function [samples,results]=week06ModelComparison(design)
% Predeclared fixed vs floating comparison; fresh seeds 101:120, no winner.
    if nargin==0
        root=fileparts(fileparts(mfilename('fullpath')));
        design=jsondecode(fileread(fullfile(root,'config','week06_robustness_design.json')));
        design.seeds=101:120; design.designId='week06-model-comparison-v1';
    end
    [samples,fixed]=week06RobustnessStudy(design);
    samples.floatingPrediction_dB=nan(height(samples),1); results=table();
    for i=1:height(fixed)
        f=fixed(i,:); mask=samples.datasetId==f.datasetId; rows=samples(mask,:);
        frequency=900e6; if f.linkId=="video5735", frequency=5735e6; end
        a=struct('linkId',char(f.linkId),'frequency_Hz',frequency,'frequency_provenance','ASSUMED', ...
            'distance_m',rows.distance_m,'txHeight_m',2,'rxHeight_m',2, ...
            'environment','ideal-unobstructed','los',true,'provenance','ASSUMED');
        s=struct('datasetId',char(f.datasetId),'linkId',char(f.linkId),'provenance','ASSUMED', ...
            'responseUnit','dB','predictionRef',[char(f.datasetId) ':predeclared-comparison'], ...
            'partitionRef','week06-model-comparison-v1:frozen-blocks', ...
            'sampleId',string(rows.time_s),'blockId',rows.blockId,'role',rows.role, ...
            'distance_m',rows.distance_m,'observed_dB',rows.observed_dB);
        status="FIT_OK"; n=NaN; offset=NaN; calError=NaN; holdError=NaN; bias=NaN; sensitivity=NaN;
        try
            r=fitSyntheticFloatingIntercept(s,a,10);
            samples.floatingPrediction_dB(mask)=r.predicted_dB;
            n=r.exponent; offset=r.interceptOffsetFromFSPL_dB;
            calError=r.metrics.calibration.rmse_dB; holdError=r.metrics.holdout.rmse_dB;
            bias=r.metrics.holdout.bias_dB; sensitivity=max(r.predictionSensitivity(rows.role=="HOLDOUT"));
        catch err
            if ~any(strcmp(err.identifier,{'floating:Exponent','floating:Identifiability'})), rethrow(err); end
            status=string(err.identifier);
        end
        results=[results;table(f.datasetId,f.linkId,f.caseId,f.seed,f.status,f.exponent, ...
            f.calibrationRMSE_dB,f.holdoutRMSE_dB,status,n,offset,calError,holdError,bias,sensitivity, ...
            f.fsplHoldoutRMSE_dB,'VariableNames',{'datasetId','linkId','caseId','seed', ...
            'fixedStatus','fixedExponent','fixedCalRMSE_dB','fixedHoldoutRMSE_dB', ...
            'floatingStatus','floatingExponent','floatingOffset_dB','floatingCalRMSE_dB', ...
            'floatingHoldoutRMSE_dB','floatingHoldoutBias_dB','floatingMaxHoldoutSensitivity', ...
            'fsplHoldoutRMSE_dB'})]; %#ok<AGROW>
    end
end

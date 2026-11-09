function [samples, runs] = week06RobustnessStudy(design)
%WEEK06ROBUSTNESSSTUDY Frozen synthetic stress study; local RNG, no file I/O.
% A caller-supplied design is only for tests; production loads versioned JSON.
    if nargin==0
        root=fileparts(fileparts(mfilename('fullpath')));
        design=jsondecode(fileread(fullfile(root,'config','week06_robustness_design.json')));
    end
    [design,role,block,t]=week06StudyDesign(design);
    count=numel(t); samples=table(); runs=table(); links=design.linkIds;
    for k=1:numel(links)
        f=design.frequencies_Hz(k); d0=design.referenceDistance_m;
        intercept=freeSpacePathLoss(d0,f);
        for c=1:numel(design.cases)
            caseId=char(design.cases{c});
            for seed=design.seeds(:)'
                stream=RandStream('mt19937ar','Seed',seed); % never global rng
                innovation=randn(stream,count,1)*design.noiseSigma_dB;
                distance=d0*10.^(1+t/count);
                cal=role=="CALIBRATION"; hold=role=="HOLDOUT";
                noise=innovation;
                switch caseId
                    case 'clean', noise(:)=0;
                    case 'correlated-noise'
                        rho=design.correlationCoefficient;
                        for j=2:count
                            noise(j)=rho*noise(j-1)+sqrt(1-rho^2)*innovation(j);
                        end
                    case 'narrow-calibration'
                        distance(cal)=d0*(1+design.narrowRelativeStep*(1:nnz(cal))');
                end
                x=10*log10(distance/d0);
                observation=intercept+design.generatingExponent*x+noise;
                switch caseId
                    case 'intercept-offset', observation=observation+design.interceptOffset_dB;
                    case 'holdout-shift', observation(hold)=observation(hold)+design.holdoutShift_dB;
                    case 'calibration-outlier', observation(1)=observation(1)+design.outlierOffset_dB;
                end
                id=sprintf('%s-%s-%s-%02d',design.designId,links{k},caseId,seed);
                s=struct('datasetId',id,'linkId',links{k},'provenance','ASSUMED', ...
                    'responseUnit','dB','predictionRef',[id ':fixed-ci'], ...
                    'partitionRef',[design.designId ':frozen-blocks'], ...
                    'sampleId',string(t),'blockId',block,'role',role, ...
                    'distance_m',distance,'observed_dB',observation);
                a=struct('linkId',links{k},'frequency_Hz',f,'frequency_provenance','ASSUMED', ...
                    'distance_m',distance,'txHeight_m',2,'rxHeight_m',2, ...
                    'environment','ideal-unobstructed','los',true,'provenance','ASSUMED');
                diag=week06CalibrationDiagnostics(distance,observation,role,f,d0);
                prediction=nan(count,1); exponent=NaN; calRMSE=NaN; holdRMSE=NaN; holdMAE=NaN; bias=NaN;
                status="FIT_OK";
                try
                    fit=fitSyntheticCloseIn(s,a,d0);
                    prediction=fit.predicted_dB; exponent=fit.exponent;
                    calRMSE=fit.fittedMetrics.calibration.rmse_dB;
                    holdRMSE=fit.fittedMetrics.holdout.rmse_dB;
                    holdMAE=fit.fittedMetrics.holdout.mae_dB; bias=fit.fittedMetrics.holdout.bias_dB;
                catch err
                    if ~strcmp(err.identifier,'fit:Exponent'), rethrow(err); end
                    status="REJECTED_NONPOSITIVE_EXPONENT"; % retain failures, no retries
                end
                fspl=intercept+2*x; e=fspl(hold)-observation(hold);
                fsplRMSE=sqrt(mean(e.^2)); sensitivity=1/norm(x(cal));
                sample=table(repmat(string(id),count,1),t,role,block,distance, ...
                    observation,prediction,fspl,'VariableNames',{'datasetId','time_s','role', ...
                    'blockId','distance_m','observed_dB','fittedPrediction_dB','fsplPrediction_dB'});
                sample.fixedDiagnosticPrediction_dB=diag.fixedDiagnosticPrediction_dB;
                samples=[samples;sample]; %#ok<AGROW>
                run=table(string(id),string(links{k}),string(caseId),seed,status,exponent, ...
                    calRMSE,holdRMSE,holdMAE,bias,fsplRMSE,sensitivity, ...
                    max(distance(cal)),max(distance(hold)), ...
                    'VariableNames',{'datasetId','linkId','caseId','seed','status','exponent', ...
                    'calibrationRMSE_dB','holdoutRMSE_dB','holdoutMAE_dB','holdoutBias_dB', ...
                    'fsplHoldoutRMSE_dB','slopeSensitivity_per_dB','maxCalibrationDistance_m', ...
                    'maxHoldoutDistance_m'});
                run.unconstrainedExponent=diag.fixedUnconstrainedExponent;
                run.maxHoldoutSensitivity=diag.fixedMaxHoldoutSensitivity;
                runs=[runs;run]; %#ok<AGROW>
            end
        end
    end
end

function result = comparePropagationCandidates(s, candidate)
%COMPAREPROPAGATIONCANDIDATES Isolated Week5 synthetic comparison, not a fit.
% s: linkId telemetry900/video5735; frequency_Hz [Hz]; distance_m [m]
% (slant range), txHeight_m/rxHeight_m [m AGL], environment, los, provenance.
% candidate: model fspl/log-distance; for log-distance referenceDistance_m [m]
% and exponent [dimensionless]. All scenario parameters must be ASSUMED.
% FSPL: P.525-5, existing freeSpacePathLoss. Log-distance: FSPL(d0,f) +
% 10*n*log10(d/d0); see WEEK05_RESEARCH. No stochastic shadowing, terrain,
% diffraction, reflected ray, antenna gains, receiver margin or calibration.
% LOS and heights are eligibility metadata, not a Fresnel-clearance proof.
    arguments
        s (1,1) struct
        candidate (1,1) struct
    end
    required={'linkId','frequency_Hz','distance_m','txHeight_m', ...
        'rxHeight_m','environment','los','provenance','frequency_provenance'};
    if ~all(isfield(s,required)) || ~isfield(candidate,'model')
        error('propagation:MissingInput','Explicit scenario and model required.');
    end
    validateattributes(s.frequency_Hz,{'double'},{'scalar','real','finite','positive'});
    validateattributes(s.distance_m,{'double'},{'vector','nonempty','real','finite','positive'});
    validateattributes(s.txHeight_m,{'double'},{'scalar','real','finite','positive'});
    validateattributes(s.rxHeight_m,{'double'},{'scalar','real','finite','positive'});
    if ~isequal(s.provenance,'ASSUMED')
        error('propagation:SyntheticOnly','Measured/fitted inputs are not authorized by this interface.');
    end
    if ~isequal(s.environment,'ideal-unobstructed') || ~isequal(s.los,true)
        error('propagation:Applicability','This increment requires explicit ideal unobstructed LOS.');
    end
    if ~any(strcmp(s.linkId,{'telemetry900','video5735'}))
        error('propagation:Link','Unknown link identity; RC is excluded.');
    end
    % IDs identify the two legacy link roles, NOT an enforced channel value.
    % Frequency remains the explicit scenario input. Configured role envelopes
    % catch accidental telemetry/video swaps; they are NOT licensed bands or
    % verified hardware operating limits.
    if ~isequal(s.frequency_provenance,'ASSUMED')
        error('propagation:FrequencyProvenance','Synthetic channel must explicitly be ASSUMED.');
    end
    f=s.frequency_Hz;
    bands=jsondecode(fileread(fullfile(fileparts(mfilename('fullpath')), ...
        '..','..','config','link_role_bands.json')));
    band=bands.roles.(s.linkId);
    if ~isequal(bands.schemaVersion,1) || ~strcmp(band.provenance,'ASSUMED') || ...
            isempty(band.sourceRef) || numel(band.frequencyRange_Hz)~=2 || ...
            any(~isfinite(band.frequencyRange_Hz)) || band.frequencyRange_Hz(1)<=0 || ...
            band.frequencyRange_Hz(1)>=band.frequencyRange_Hz(2)
        error('propagation:RoleBandConfig','Explicit valid ASSUMED role envelope required.');
    end
    if f<band.frequencyRange_Hz(1) || f>band.frequencyRange_Hz(2)
        error('propagation:LinkFrequency','Configured frequency conflicts with the link role envelope.');
    end
    d=s.distance_m(:);
    if any(d<abs(s.txHeight_m-s.rxHeight_m))
        error('propagation:Geometry','Slant range cannot be below the vertical separation.');
    end
    baseline=arrayfun(@(x)freeSpacePathLoss(x,f),d);
    switch candidate.model
        case 'fspl'
            loss=baseline;
        case 'log-distance'
            if ~all(isfield(candidate,{'referenceDistance_m','exponent'}))
                error('propagation:MissingInput','Explicit ASSUMED reference distance and exponent required.');
            end
            validateattributes(candidate.referenceDistance_m,{'double'},{'scalar','real','finite','positive'});
            validateattributes(candidate.exponent,{'double'},{'scalar','real','finite','positive'});
            d0=candidate.referenceDistance_m;
            if any(d<d0)
                error('propagation:BelowReference','No extrapolation below reference distance.');
            end
            loss=freeSpacePathLoss(d0,f)+10*candidate.exponent*(log10(d)-log10(d0));
        otherwise
            error('propagation:Unimplemented','Candidate has no reviewed implementation in this increment.');
    end
    result=struct('schemaVersion',1,'linkId',s.linkId,'model',candidate.model, ...
        'scenario',s,'candidate',candidate,'distance_m',d,'pathLoss_dB',loss, ...
        'fspl_dB',baseline,'deltaFromFSPL_dB',loss-baseline, ...
        'inputProvenance','ASSUMED','outputProvenance','DERIVED', ...
        'status','SYNTHETIC_UNCALIBRATED','modelApproval','PENDING', ...
        'marginAvailable',false,'receiverThreshold_dBm',NaN);
end

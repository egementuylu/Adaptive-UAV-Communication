function assessment=assessPropagationDataReadiness(m)
%ASSESSPROPAGATIONDATAREADINESS Audit declared prerequisites, never authorize fit.
% Input manifest contains explicit dataset kind/radio family and evidence-backed
% VERIFIED/PENDING check declarations. This function does not verify evidence
% authenticity, decode RSSI, fit a model, or substitute for named human review.
    required={'schemaVersion','datasetKind','datasetRadioFamily','targetRadioFamily','checks'};
    if ~isstruct(m)||~isscalar(m)||~all(isfield(m,required))||~isequal(m.schemaVersion,1)
        error('qa:Schema','Readiness manifest schema v1 required.');
    end
    ids={'rawIdentity','recordLevelQa','timeAlignment','radioDecoding', ...
        'antennaGeometry','linkConfiguration','calibrationHoldout','independentReview'};
    if ~isstruct(m.checks)||~isscalar(m.checks)||~isequal(sort(fieldnames(m.checks)),sort(ids'))
        error('qa:Schema','Exactly the declared eight prerequisite checks are required.');
    end
    kinds={'MEASURED_RAW','SYNTHETIC'};
    if ~any(strcmp(m.datasetKind,kinds))||~ischar(m.datasetRadioFamily)||isempty(strtrim(m.datasetRadioFamily))|| ...
            ~ischar(m.targetRadioFamily)||isempty(strtrim(m.targetRadioFamily))
        error('qa:Schema','Explicit dataset kind and radio families required.');
    end
    blockers=strings(0,1);status=strings(8,1);evidence=strings(8,1);
    if ~strcmp(m.datasetKind,'MEASURED_RAW'),blockers(end+1)="SYNTHETIC_NOT_MEASURED";end
    if ~strcmp(m.datasetRadioFamily,m.targetRadioFamily),blockers(end+1)="RADIO_FAMILY_MISMATCH";end
    for k=1:numel(ids)
        c=m.checks.(ids{k});
        if ~isstruct(c)||~isscalar(c)||~all(isfield(c,{'status','evidenceRef'}))|| ...
                ~ischar(c.status)||~any(strcmp(c.status,{'VERIFIED','PENDING'}))||~ischar(c.evidenceRef)
            error('qa:Schema','Each check requires explicit status and evidenceRef.');
        end
        if strcmp(c.status,'VERIFIED')&&isempty(strtrim(c.evidenceRef))
            error('qa:Evidence','VERIFIED declaration without an evidence reference.');
        end
        status(k)=string(c.status);evidence(k)=string(c.evidenceRef);
        if ~strcmp(c.status,'VERIFIED'),blockers(end+1)=string(ids{k});end
    end
    satisfied=isempty(blockers);state='BLOCKED';
    if satisfied,state='REVIEW_REQUIRED';end
    assessment=struct('schemaVersion',1,'status',state,'prerequisitesSatisfied',satisfied, ...
        'fittingAuthorized',false,'blockers',blockers,'declarations', ...
        table(string(ids'),status,evidence,'VariableNames',{'check','status','evidenceRef'}), ...
        'scope','DECLARED_EVIDENCE_AUDIT_ONLY');
end

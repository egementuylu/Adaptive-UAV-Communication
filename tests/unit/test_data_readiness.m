function tests=test_data_readiness
    tests=functiontests(localfunctions);
end
function testCurrentManifestCannotAuthorizeFitting(tc)
    a=assessPropagationDataReadiness(fixture());
    verifyEqual(tc,a.status,'BLOCKED');verifyFalse(tc,a.fittingAuthorized);
    verifyFalse(tc,a.prerequisitesSatisfied);
    verifyTrue(tc,any(a.blockers=="RADIO_FAMILY_MISMATCH"));
    verifyEqual(tc,sum(a.declarations.status=="VERIFIED"),1);
end
function testCompleteDeclarationsStillRequireHumanReview(tc)
    m=completeFixture();a=assessPropagationDataReadiness(m);
    verifyEqual(tc,a.status,'REVIEW_REQUIRED');verifyTrue(tc,a.prerequisitesSatisfied);
    verifyFalse(tc,a.fittingAuthorized);verifyEmpty(tc,a.blockers);
end
function testRadioFamilyMismatchIsNotRemovedByPaperwork(tc)
    m=completeFixture();m.targetRadioFamily='RFD900x';
    a=assessPropagationDataReadiness(m);verifyEqual(tc,a.blockers,"RADIO_FAMILY_MISMATCH");
end
function testSyntheticCannotBecomeMeasuredByPassingChecks(tc)
    m=completeFixture();m.datasetKind='SYNTHETIC';
    a=assessPropagationDataReadiness(m);verifyEqual(tc,a.blockers,"SYNTHETIC_NOT_MEASURED");
end
function testVerifiedWithoutEvidenceRejects(tc)
    m=completeFixture();m.checks.rawIdentity.evidenceRef=' ';
    verifyError(tc,@()assessPropagationDataReadiness(m),'qa:Evidence');
end
function testMissingAndUnknownCheckReject(tc)
    m=fixture();m.checks=rmfield(m.checks,'radioDecoding');
    verifyError(tc,@()assessPropagationDataReadiness(m),'qa:Schema');
    m=fixture();m.checks.extra=m.checks.rawIdentity;
    verifyError(tc,@()assessPropagationDataReadiness(m),'qa:Schema');
end
function testUnrecognizedApprovalStatusRejects(tc)
    m=fixture();m.checks.recordLevelQa.status='PASS';
    verifyError(tc,@()assessPropagationDataReadiness(m),'qa:Schema');
end
function m=fixture()
    root=fileparts(fileparts(fileparts(mfilename('fullpath'))));
    m=jsondecode(fileread(fullfile(root,'config','week05_data_readiness.json')));
end
function m=completeFixture()
% Synthetic test declarations only, NOT a real review or approval record.
    m=fixture();m.targetRadioFamily='RFD868x';names=fieldnames(m.checks);
    for k=1:numel(names)
        m.checks.(names{k})=struct('status','VERIFIED','evidenceRef','TEST_FIXTURE_NOT_REAL_REVIEW');
    end
end

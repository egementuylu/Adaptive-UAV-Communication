function tests=test_measurement_clock
    tests=functiontests(localfunctions);
end
function testOrderedAndExactBounds(tc)
    a=auditMeasurementClock([0 1 flintmax]);verifyTrue(tc,a.alignmentEligible);
    verifyEqual(tc,a.maxDeltaUS,flintmax-1);verifyFalse(tc,a.fittingAuthorized);
end
function testRegressionPreservesOrder(tc)
    a=auditMeasurementClock([10 30 20 40]);verifyEqual(tc,a.regressionIndices,3);
    verifyFalse(tc,a.alignmentEligible);verifyEqual(tc,a.minDeltaUS,-10);
end
function testDuplicatesRejectAlignment(tc)
    a=auditMeasurementClock([1 1 2]);verifyEqual(tc,a.duplicateIndices,2);
    verifyFalse(tc,a.alignmentEligible);
end
function testSingleCannotAlign(tc)
    a=auditMeasurementClock(0);verifyFalse(tc,a.alignmentEligible);verifyEmpty(tc,a.minDeltaUS);
end
function testInvalidInputs(tc)
    bad={[],[1 NaN],[1 Inf],[-1 0],[0 .5],[1 2;3 4],1i,'123',flintmax+2};
    for k=1:numel(bad),verifyError(tc,@()auditMeasurementClock(bad{k}),'qa:Clock');end
end

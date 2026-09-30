function tests = test_units
%TEST_UNITS Week 1 unit tests for RF unit conversions.
%   Scope (PROJECT_DECISIONS.md D-011): power ratio <-> dB, mW <-> dBm and
%   input-domain checks only. No EIRP, antenna-gain or link-budget code.
%
%   Run from the repository root:
%       startupProject
%       results = runtests('tests/unit/test_units.m'); assertSuccess(results)
%
%   Conversion expressions are kept as local helpers inside this file
%   (WEEK01_IMPLEMENTATION.md): no RF library is created in Week 1.
%
%   All inputs are SYNTHETIC learning values (ASSUMED), not hardware
%   parameters. RFD868x settings 10/30 are device settings, not dBm, and
%   are not used here.
%
%   Expected values come from independent hand calculations
%   (docs/weekly/weekly_notes/), never from the expression under test.

    tests = functiontests(localfunctions);   % collect local functions whose
                                             % names start/end with "test"
end

%% ========================== TESTS ===================================

function test_mW2dBm_referencePoints(testCase)
% Known reference points: 1 mW = 0 dBm, 100 mW = 20 dBm, 1000 mW = 30 dBm.
% Hand values are exact, so the tolerance only absorbs floating-point error.
    P_mW         = [1 100 1000];                 % [mW]  synthetic inputs
    expected_dBm = [0 20 30];                    % [dBm] from hand calculation
    actual_dBm   = local_mW2dBm(P_mW);
    verifyEqual(testCase, actual_dBm, expected_dBm, 'AbsTol', 1e-12);
end

function test_dBm2mW_referencePoints(testCase)
% Independent hand references: 0/20/30 dBm = 1/100/1000 mW.
% Exact references; relative tolerance only absorbs floating-point error.
    P_dBm       = [0 20 30];                    % [dBm] synthetic inputs
    expected_mW = [1 100 1000];                 % [mW] hand references
    actual_mW   = local_dBm2mW(P_dBm);
    verifyEqual(testCase, actual_mW, expected_mW, 'RelTol', 1e-12);
end

function test_ratio2dB_referencePoints(testCase)
% Independent power-ratio references also verify the factor 10 in log10.
% Exact references; absolute tolerance covers the zero-dB reference.
    ratio       = [1 10 100];                   % [-] synthetic inputs
    expected_dB = [0 10 20];                    % [dB] hand references
    actual_dB   = local_ratio2dB(ratio);
    verifyEqual(testCase, actual_dB, expected_dB, 'AbsTol', 1e-12);
end

function test_dB2ratio_referencePoints(testCase)
% +3 dB ~ 1.995, +6 dB ~ 3.981, -3 dB ~ 0.501 (hand values, 3 decimals).
% Tolerance 1e-3 matches the precision of the rounded references
% (largest true deviation ~2.6e-4 at +3 dB); 1e-12 would fail a correct formula.
    x_dB          = [3 6 -3];                    % [dB]
    expectedRatio = [1.995 3.981 0.501];         % [-]  power ratio, hand calc
    actualRatio   = local_dB2ratio(x_dB);
    verifyEqual(testCase, actualRatio, expectedRatio, 'AbsTol', 1e-3);
end

function test_ratio2dB_unityAndReciprocal(testCase)
% Property checks (WEEK01_IMPLEMENTATION check #4):
%   1) unity ratio -> 0 dB (no gain, no loss; log10(1) = 0)
%   2) ratio r and 1/r -> equal magnitude, opposite sign
%      because log10(1/r) = -log10(r).
% Not circular: a wrong formula (e.g. an added offset) breaks property 2.
    verifyEqual(testCase, local_ratio2dB(1), 0, 'AbsTol', 1e-12);

    r = [2 10 1000];                             % [-] synthetic ratios
    verifyEqual(testCase, local_ratio2dB(1 ./ r), -local_ratio2dB(r), 'AbsTol', 1e-12);
end

function test_mW_dBm_roundTrip(testCase)
% mW -> dBm -> mW must return the original value.
% This is a round-trip consistency check for the approved Week 1 conversion.
% Includes 0.5 mW (< 1 mW) to show sub-milliwatt powers are handled.
% RelTol is used because inputs span 0.5 ... 1000 mW (3+ decades).
    P_mW      = [0.5 1 2 100 1000];              % [mW]
    P_back_mW = local_dBm2mW(local_mW2dBm(P_mW));
    verifyEqual(testCase, P_back_mW, P_mW, 'RelTol', 1e-12);
end

function test_belowOnemW_givesNegativedBm(testCase)
% 0.5 mW ~ -3.010 dBm (hand calc, 3 decimals). Negative dBm is VALID:
% it only means the power is below 1 mW (check #5).
    verifyEqual(testCase, local_mW2dBm(0.5), -3.010, 'AbsTol', 1e-3);
end

function test_rejectsNonPositiveInput(testCase)
% Zero or negative linear power / power ratio is non-physical (check #5).
% log10(0) = -Inf (zero power has no finite dBm); log10(<0) silently returns
% a complex number in MATLAB. The helpers must raise an explicit error.
    verifyError(testCase, @() local_mW2dBm(0),    'test_units:invalidInput');
    verifyError(testCase, @() local_mW2dBm(-1),   'test_units:invalidInput');
    verifyError(testCase, @() local_ratio2dB(0),  'test_units:invalidInput');
    verifyError(testCase, @() local_ratio2dB(-2), 'test_units:invalidInput');
end

%% ===================== LOCAL HELPERS (not tests) ====================
% Names must NOT start or end with "test", otherwise functiontests would
% collect them as tests.

function P_dBm = local_mW2dBm(P_mW)
% Linear power [mW] -> power level [dBm].
%   P_dBm = 10*log10(P_mW / 1 mW)   (10*, because this is a power quantity)
% Domain: real, finite, > 0. Errors with 'test_units:invalidInput' otherwise.
    if ~isreal(P_mW) || any(~isfinite(P_mW(:))) || any(P_mW(:) <= 0)
        error('test_units:invalidInput', 'P_mW must be real, finite and > 0.');
    end
    P_dBm = 10 * log10(P_mW);
end

function P_mW = local_dBm2mW(P_dBm)
% Power level [dBm] -> linear power [mW].
%   P_mW = 10^(P_dBm/10)
% Any real dBm value is valid (negative dBm = power below 1 mW).
    P_mW = 10 .^ (P_dBm / 10);
end

function ratio = local_dB2ratio(x_dB)
% Level difference [dB] -> linear power ratio [-].
%   ratio = 10^(x_dB/10)
% Any real dB value is valid (negative dB = loss, ratio < 1).
    ratio = 10 .^ (x_dB / 10);
end

function x_dB = local_ratio2dB(ratio)
% Linear power ratio P2/P1 [-] -> level difference [dB].
%   x_dB = 10*log10(ratio)
% Domain: real, finite, > 0. Errors with 'test_units:invalidInput' otherwise.
    if ~isreal(ratio) || any(~isfinite(ratio(:))) || any(ratio(:) <= 0)
        error('test_units:invalidInput', 'ratio must be real, finite and > 0.');
    end
    x_dB = 10 * log10(ratio);
end
function tests = test_geometry
%TEST_GEOMETRY Week 2 unit tests for pure 3D UAV-GCS geometry.
%   Scope (WEEK02_PLAN.md): WGS84 geodetic -> ECEF -> local ENU/NED ->
%   azimuth / elevation / range. No RF, antenna, tracker, prediction,
%   Kalman, LQE or video logic.
%
%   Run from the repository root:
%       startupProject
%       results = runtests('tests/unit/test_geometry.m'); assertSuccess(results)
%
%   All vectors are SYNTHETIC (ASSUMED) GCS->UAV vectors in metres, not
%   hardware or flight-log values.
%
%   Expected values come from independent hand calculations (geometry of
%   the cardinal / diagonal directions), never from the expression under
%   test.
%
%   Sections
%     - ENU -> NED                         (Student A, enuToNed.m)
%     - ENU -> azimuth/elevation/range     (Student A, enuToAzEl.m)
%     - input validation                   (Student A/B functions)
%     - WGS84 / ECEF / ENU                 (Student B, wgs84GeodeticToEcef.m ecefDeltaToEnu.m)
%     - end-to-end geodetic -> az/el       (joint - to be added)

    tests = functiontests(localfunctions);
end

%% ============================ ENU -> NED ==============================

function test_enuToNed_orderAndSign(testCase)
% NED = [N, E, -U] by definition (WEEK02_PLAN.md conventions).
% Case 1 (positive Up):  ENU [20, 50, 30]   -> NED [50, 20, -30]
% Case 2 (negative Up):  ENU [-5, 7, -12]   -> NED [7, -5, 12]
% Exact comparison: the function only copies values and flips one sign,
% so no floating-point rounding can occur.
    [n, e, d] = enuToNed(20, 50, 30);
    verifyEqual(testCase, [n, e, d], [50, 20, -30]);

    [n, e, d] = enuToNed(-5, 7, -12);
    verifyEqual(testCase, [n, e, d], [7, -5, 12]);
end

%% ===================== ENU -> AZIMUTH / ELEVATION =====================
% Tolerance policy
%   exactTol = 1e-12  for references that are exact (0, 45, 90 deg, 100 m).
%     atan2d/hypot are accurate to a few ULP; at 100 m or 360 deg one ULP
%     is ~1e-14 ... 6e-14, so 1e-12 only absorbs rounding, never a wrong
%     formula (the smallest formula error we care about is >> 1e-6).
%   Rounded hand references use a tolerance matching their printed digits.

function test_enuToAzEl_cardinalDirections(testCase)
% Pure North/East/South/West at 100 m, on the horizon (U = 0).
% By the project definition (North = 0, clockwise):
%   N -> 0, E -> 90, S -> 180, W -> 270 deg; El = 0; Rh = Rs = 100 m.
    exactTol = 1e-12;
    %          E     N     U    Az    El   Rh   Rs
    cases = [  0,  100,   0,    0,   0,  100, 100;   % North
             100,    0,   0,   90,   0,  100, 100;   % East
               0, -100,   0,  180,   0,  100, 100;   % South
            -100,    0,   0,  270,   0,  100, 100];  % West
    checkAzElCases(testCase, cases, exactTol);
end

function test_enuToAzEl_horizontalDiagonals(testCase)
% One diagonal per quadrant, |E| = |N| = 100 m, U = 0.
% Equal |E| and |N| means the direction bisects the quadrant:
%   NE 45, SE 135, SW 225, NW 315 deg.
% Rh = Rs = 100*sqrt(2) m (Pythagoras with two equal 100 m legs).
% SW and NW exercise the negative atan2d branch that mod(.,360) wraps.
    exactTol = 1e-12;
    r = 100 * sqrt(2);
    %          E     N    U    Az   El  Rh  Rs
    cases = [100,  100,   0,   45,  0,  r,  r;    % NE
             100, -100,   0,  135,  0,  r,  r;    % SE
            -100, -100,   0,  225,  0,  r,  r;    % SW
            -100,  100,   0,  315,  0,  r,  r];   % NW
    checkAzElCases(testCase, cases, exactTol);
end

function test_enuToAzEl_3dDiagonal(testCase)
% ENU [100, 100, 100] (hand calculation):
%   Az = 45 deg (E = N)
%   Rh = 100*sqrt(2) ~= 141.421356 m
%   El = atan(100 / (100*sqrt(2))) = atan(1/sqrt(2)) ~= 35.26438968 deg
%   Rs = 100*sqrt(3) ~= 173.205081 m
% Rounded references -> tolerance follows the printed precision:
%   El printed to 1e-8 deg  (true error of the literal ~3e-9)
%   Rh, Rs printed to 1e-6 m (true error of the literals ~2.4e-7)
    [az, el, rh, rs] = enuToAzEl(100, 100, 100);
    verifyEqual(testCase, az, 45,           'AbsTol', 1e-12);
    verifyEqual(testCase, el, 35.26438968,  'AbsTol', 1e-8);
    verifyEqual(testCase, rh, 141.421356,   'AbsTol', 1e-6);
    verifyEqual(testCase, rs, 173.205081,   'AbsTol', 1e-6);
end

function test_enuToAzEl_verticalUp(testCase)
% UAV directly above the GCS: no horizontal direction exists.
%   Az = NaN (undefined), El = +90 deg, Rh = 0, Rs = |U| = 100 m.
    [az, el, rh, rs] = enuToAzEl(0, 0, 100);
    verifyTrue(testCase, isnan(az), 'Vertical-axis azimuth must be NaN.');
    verifyEqual(testCase, el, 90,  'AbsTol', 1e-12);
    verifyEqual(testCase, rh, 0);
    verifyEqual(testCase, rs, 100, 'AbsTol', 1e-12);
end

function test_enuToAzEl_verticalDown(testCase)
% UAV directly below the GCS reference (synthetic case).
%   Az = NaN, El = -90 deg, Rh = 0, Rs = |U| = 100 m (range is never negative).
    [az, el, rh, rs] = enuToAzEl(0, 0, -100);
    verifyTrue(testCase, isnan(az), 'Vertical-axis azimuth must be NaN.');
    verifyEqual(testCase, el, -90, 'AbsTol', 1e-12);
    verifyEqual(testCase, rh, 0);
    verifyEqual(testCase, rs, 100, 'AbsTol', 1e-12);
end

function test_enuToAzEl_zeroRange(testCase)
% UAV at the GCS: neither a horizontal nor a vertical direction exists.
%   Az = NaN, El = NaN, Rh = 0, Rs = 0.
% Guards against MATLAB's atan2d(0,0) = 0 being reported as "North, horizon".
    [az, el, rh, rs] = enuToAzEl(0, 0, 0);
    verifyTrue(testCase, isnan(az), 'Zero-range azimuth must be NaN.');
    verifyTrue(testCase, isnan(el), 'Zero-range elevation must be NaN.');
    verifyEqual(testCase, rh, 0);
    verifyEqual(testCase, rs, 0);
end

function test_enuToAzEl_azimuthWrapStaysBelow360(testCase)
% E = -1e-14 m, N = 100 m: true azimuth is ~5.7e-15 deg west of North.
% mod(-5.7e-15, 360) rounds to exactly 360 in double precision; 360 is
% outside [0, 360). It is the same direction as 0, so 0 is expected.
% (Not a singularity tolerance: the vector is not on the vertical axis.)
    [az, ~, ~, ~] = enuToAzEl(-1e-14, 100, 0);
    verifyGreaterThanOrEqual(testCase, az, 0);
    verifyLessThan(testCase, az, 360);
    verifyEqual(testCase, az, 0, 'AbsTol', 1e-12);
end

%% ========================= WGS84 / ECEF / ENU =========================
% Tolerance policy: AbsTol = 0.01 for both functions below, matching the 2-decimal
%   precision the hand calculations were rounded to. This absorbs that
%   rounding without masking a real formula error: these coordinates are
%   on the order of 1e3-1e6 m, so a wrong sign or a missing e^2/rotation
%   term would produce an error many orders of magnitude larger than 0.01.
% Reference point: synthetic GCS at lat=30 deg, lon=60 deg, h=0 m.

function test_wgs84GeodeticToEcef_referencePoint(testCase)
% Hand calculation (lat=30, lon=60, h=0):
%   N(30) = a / sqrt(1 - e^2*sin^2(30))
%   X = N*cos(30)*cos(60), Y = N*cos(30)*sin(60), Z = N*(1-e^2)*sin(30)
%   Expected: X ~= 2764128.32, Y ~= 4787610.69, Z ~= 3170373.74
    [x, y, z] = wgs84GeodeticToEcef(30, 60, 0);
    verifyEqual(testCase, x, 2764128.32, 'AbsTol', 0.01);
    verifyEqual(testCase, y, 4787610.69, 'AbsTol', 0.01);
    verifyEqual(testCase, z, 3170373.74, 'AbsTol', 0.01);
end

function test_ecefDeltaToEnu_referenceOrientation(testCase)
% Hand calculation: GCS at (lat0=30, lon0=60), relative ECEF vector
% (dX,dY,dZ) = (400, 250, 120) m (synthetic UAV offset).
%   Expected: East ~= -221.41, North ~= -104.33, Up ~= 420.71
    [east, north, up] = ecefDeltaToEnu(400, 250, 120, 30, 60);
    verifyEqual(testCase, east,  -221.41, 'AbsTol', 0.01);
    verifyEqual(testCase, north, -104.33, 'AbsTol', 0.01);
    verifyEqual(testCase, up,     420.71, 'AbsTol', 0.01);
end

%% ========================== INPUT VALIDATION ==========================

function test_studentAFunctions_rejectInvalidInput(testCase)
% Public API contract (arguments blocks): finite, real, scalar, double.
% Error IDs are MATLAB's built-in validator identifiers.
    fcns = {@enuToNed, @enuToAzEl};
    for k = 1:numel(fcns)
        f = fcns{k};
        verifyError(testCase, @() f(NaN, 0, 0),       'MATLAB:validators:mustBeFinite');
        verifyError(testCase, @() f(0, Inf, 0),       'MATLAB:validators:mustBeFinite');
        verifyError(testCase, @() f(0, 0, 1 + 2i),    'MATLAB:validators:mustBeReal');
        verifyError(testCase, @() f(single(1), 0, 0), 'MATLAB:validators:mustBeA');
        verifyError(testCase, @() f(int32(1), 0, 0),  'MATLAB:validators:mustBeA');
        verifyError(testCase, @() f('1', 0, 0),       'MATLAB:validators:mustBeA');
        verifyError(testCase, @() f([1 2], 0, 0),     'MATLAB:validation:IncompatibleSize');
        verifyError(testCase, @() f([], 0, 0),        'MATLAB:validation:IncompatibleSize');
    end
end

% Check rejection of out-of-range latitude/longitude and a NaN latitude.
function test_studentBFunctions_rejectInvalidInput(testCase)
    verifyError(testCase, @() wgs84GeodeticToEcef(95, 0, 0),  'MATLAB:validators:mustBeInRange');
    verifyError(testCase, @() wgs84GeodeticToEcef(0, 200, 0), 'MATLAB:validators:mustBeInRange');
    verifyError(testCase, @() ecefDeltaToEnu(0, 0, 0, 95, 0),  'MATLAB:validators:mustBeInRange');
    verifyError(testCase, @() ecefDeltaToEnu(0, 0, 0, 0, 200), 'MATLAB:validators:mustBeInRange');
    verifyError(testCase, @() wgs84GeodeticToEcef(NaN, 0, 0), 'MATLAB:validators:mustBeFinite');
end

%% ===================== LOCAL HELPERS (not tests) ======================
% Names must NOT start or end with "test" (functiontests would collect them).

function checkAzElCases(testCase, cases, tol)
% cases: one row per case, columns [E N U expectedAz expectedEl expectedRh expectedRs].
    for k = 1:size(cases, 1)
        c = cases(k, :);
        [az, el, rh, rs] = enuToAzEl(c(1), c(2), c(3));
        label = sprintf('ENU [%g, %g, %g]', c(1), c(2), c(3));
        verifyEqual(testCase, az, c(4), 'AbsTol', tol, [label ' azimuth']);
        verifyEqual(testCase, el, c(5), 'AbsTol', tol, [label ' elevation']);
        verifyEqual(testCase, rh, c(6), 'AbsTol', tol, [label ' horizontal range']);
        verifyEqual(testCase, rs, c(7), 'AbsTol', tol, [label ' slant range']);
    end
end

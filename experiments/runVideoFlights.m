function results = runVideoFlights(outDir)
%RUNVIDEOFLIGHTS Fixed vs adaptive video on the four Studio synthetic flights.
%
%   startupProject; results = runVideoFlights();
%   startupProject; results = runVideoFlights('results/processed/video');
%
%   Purpose
%     Rebuild the same four flights that Adaptive UAV Studio shows
%     (overhead-miss-0/5/20 and wgs84-tracker) with the same science
%     functions and configs as Studio's studioExport.m, then for every
%     sample compute the 5 GHz video capacity and run both bitrate
%     policies on it.
%
%   Inputs per sample (from the existing tracker simulation)
%     slant range [m]                 -> path loss
%     sim.video.attenuation_dB [dB]   -> pointing loss of the ground antenna
%                                        (ASSUMED synthetic pattern)
%   Models
%     videoLinkCapacity      (config/video_5g_link.json)
%     simulateVideoPolicies  (config/video_policy.json)
%
%   Outputs
%     results(j): struct per flight (id, time, range, pointing loss,
%     capacity, mcs, fixed, adaptive, summaries).
%     One JSON per flight in outDir (default results/processed/video,
%     git-ignored) plus summary.csv and one PNG per flight.
%
%   Labels
%     Flights: ASSUMED synthetic. Capacity: SIMULATED / DATASHEET-BASED.
%     Not a measured video link.

    if nargin < 1, outDir = fullfile('results','processed','video'); end
    if ~isfolder(outDir), mkdir(outDir); end

    linkCfg   = jsondecode(fileread('config/video_5g_link.json'));
    policyCfg = jsondecode(fileread('config/video_policy.json'));
    flights   = buildStudioFlights();

    results = struct([]);
    rows = cell(numel(flights), 9);
    for j = 1:numel(flights)
        f = flights(j);
        cap = videoLinkCapacity(f.range_m, f.pointingLoss_dB, linkCfg);
        pol = simulateVideoPolicies(f.time_s, cap.capacity_Mbps, policyCfg);

        r = struct();
        r.id = f.id;
        r.flightProvenance = 'ASSUMED synthetic flight (same as Studio)';
        r.capacityLabel = cap.label;
        r.linkConfig = linkCfg.id;
        r.policyConfig = policyCfg.id;
        r.time_s = f.time_s;
        r.range_m = f.range_m;
        r.pointingLoss_dB = f.pointingLoss_dB;
        r.rxPower_dBm = cap.rxPower_dBm;
        r.margin_dB = cap.margin_dB;
        r.pathLoss_dB = cap.pathLoss_dB;
        r.hardware = struct('tx','Bullet AC (B-DB-AC) datasheet TX table', ...
            'txAntenna_dBi',linkCfg.txGain_dBi.value,'rxAntenna_dBi',linkCfg.rxGain_dBi.value, ...
            'polarizationLoss_dB',linkCfg.polarizationLoss_dB.value,'txFeedLoss_dB',linkCfg.txFeedLoss_dB.value);
        r.mcsIndex = cap.mcsIndex;
        r.mcsLabel = cap.mcsLabel;
        r.capacity_Mbps = cap.capacity_Mbps;
        r.fixed = pol.fixed;
        r.adaptive = pol.adaptive;
        if j == 1, results = r; else, results(j) = r; end

        rows(j,:) = {f.id, f.time_s(end)-f.time_s(1), min(cap.capacity_Mbps), ...
            pol.fixed.summary.totalLoss_fraction*100, ...
            pol.adaptive.summary.totalLoss_fraction*100, ...
            pol.fixed.summary.maxFiniteDelay_s, pol.adaptive.summary.maxFiniteDelay_s, ...
            pol.adaptive.summary.meanBitrate_Mbps, pol.fixed.summary.timeLinkDown_s};

        writeJson(fullfile(outDir, [f.id '.json']), r);
        plotFlight(r, fullfile(outDir, [f.id '.png']));
    end

    summary = cell2table(rows, 'VariableNames', {'flight','duration_s', ...
        'minCapacity_Mbps','fixedLoss_pct','adaptiveLoss_pct', ...
        'fixedMaxDelay_s','adaptiveMaxDelay_s','adaptiveMeanBitrate_Mbps', ...
        'linkDown_s'});
    writetable(summary, fullfile(outDir, 'summary.csv'));
    disp(summary);
    fprintf('SIMULATED / DATASHEET-BASED on ASSUMED synthetic flights. Output: %s\n', outDir);
end

function flights = buildStudioFlights()
% Same construction as Adaptive-UAV-Studio studio/matlab/studioExport.m.
    cfg = jsondecode(fileread('config/cp_l1_002_synthetic_overhead.json'));
    misses = [0 5 20];
    flights = struct([]);
    for j = 1:4
        if j <= 3
            tr = cfg.tracker;
            s = cfg.scenario;
            t  = (0:s.outputPeriod_s:s.duration_s).';
            tc = (0:s.commandPeriod_s:s.duration_s).';
            los = syntheticOverheadLos(t, s.eastSpeed_m_s(1), misses(j), s.heightUp_m(1), s.crossingTime_s);
            cmd = syntheticOverheadLos(tc, s.eastSpeed_m_s(1), misses(j), s.heightUp_m(1), s.crossingTime_s);
            tele = cfg.telemetry; vid = cfg.video;
            id = sprintf('overhead-miss-%g', misses(j));
        else
            cw = jsondecode(fileread('config/week04_tracker_synthetic_case.json'));
            tr = cw.tracker;
            t  = (0:cw.trajectory.outputStep_s:cw.trajectory.duration_s).';
            tc = (0:cw.commandPeriod_s:cw.trajectory.duration_s).';
            los = geoSeries(t, cw); cmd = geoSeries(tc, cw);
            tele = cw.telemetry; vid = cw.video;
            id = 'wgs84-tracker';
        end
        tr.commandTime_s = tc;
        tr.commandAz_deg = cmd.azimuth_deg;
        tr.commandEl_deg = cmd.elevation_deg;
        sim = simulateCommonTrackerLinks(t, los.azimuth_deg, los.elevation_deg, ...
            los.slantRange_m, tr, tele, vid);
        f = struct('id', id, 'time_s', t, 'range_m', los.slantRange_m(:), ...
            'pointingLoss_dB', sim.video.attenuation_dB(:));
        if j == 1, flights = f; else, flights(j) = f; end
    end
end

function los = geoSeries(t, c)
% Copy of studioExport.m geoSeries (sinusoidal longitude sweep).
    n = numel(t);
    e = zeros(n,1); north = e; u = e; az = e; el = e; horizontal = e; range = e;
    [x0,y0,z0] = wgs84GeodeticToEcef(c.gcs.latitude_deg, c.gcs.longitude_deg, c.gcs.heightEllipsoid_m);
    lat = c.trajectory.latitude_deg*ones(n,1);
    lon = c.trajectory.longitudeBase_deg + c.trajectory.longitudeAmplitude_deg*sin(2*pi*t/c.trajectory.duration_s);
    h = c.trajectory.ellipsoidHeight_m*ones(n,1);
    for k = 1:n
        [x,y,z] = wgs84GeodeticToEcef(lat(k), lon(k), h(k));
        [e(k),north(k),u(k)] = ecefDeltaToEnu(x-x0, y-y0, z-z0, c.gcs.latitude_deg, c.gcs.longitude_deg);
        [az(k),el(k),horizontal(k),range(k)] = enuToAzEl(e(k), north(k), u(k));
    end
    los = struct('azimuth_deg',az,'elevation_deg',el,'horizontalRange_m',horizontal,'slantRange_m',range);
end

function plotFlight(r, file)
    fig = figure('Visible','off','Position',[100 100 900 600]);
    cleanup = onCleanup(@() close(fig));
    tiledlayout(fig, 3, 1);
    nexttile;
    plot(r.time_s, r.capacity_Mbps, 'k--', r.time_s, r.fixed.bitrate_Mbps, 'r-', ...
         r.time_s, r.adaptive.bitrate_Mbps, 'b-', 'LineWidth', 1.4);
    ylabel('Mbps'); legend('capacity','fixed 3 Mbps','adaptive','Location','best');
    title(sprintf('%s  (SIMULATED, ASSUMED flight)', r.id), 'Interpreter','none');
    nexttile;
    d = @(x) min(x, 5);   % show Inf (link down) as 5 s
    plot(r.time_s, d(r.fixed.delay_s), 'r-', r.time_s, d(r.adaptive.delay_s), 'b-', 'LineWidth', 1.4);
    ylabel('queue delay [s]'); legend('fixed','adaptive','Location','best');
    nexttile;
    plot(r.time_s, 100*r.fixed.loss_fraction, 'r-', r.time_s, 100*r.adaptive.loss_fraction, 'b-', 'LineWidth', 1.4);
    ylabel('loss [%]'); xlabel('time [s]'); legend('fixed','adaptive','Location','best');
    exportgraphics(fig, file);
end

function writeJson(file, value)
    fid = fopen(file, 'w'); assert(fid ~= -1, 'Cannot write %s', file);
    c = onCleanup(@() fclose(fid));
    fwrite(fid, jsonencode(value, 'PrettyPrint', true), 'char');
end

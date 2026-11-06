function report = geodeticRfBaseline(gcs,uav,rfSpec)
%GEODETICRFBASELINE Week 2 WGS84 geometry -> ideal RF link budget.
%   gcs/uav: structs with latitude_deg, longitude_deg, heightEllipsoid_m.
%   The heights are WGS84 ellipsoidal, NOT MSL / unverified MAVLink alt.
%   rfSpec: freeSpaceLinkBudget fields excluding distance_m; always
%   derived as GCS->UAV slantRange_m (straight-line chord).
%   Pure instantaneous, synthetic L0 model; no data interpolation,
%   position age, tracker, antenna pattern or propagation calibration.
    arguments
        gcs (1,1) struct
        uav (1,1) struct
        rfSpec (1,1) struct
    end
    keys = {'latitude_deg','longitude_deg','heightEllipsoid_m'};
    for i = 1:numel(keys)
        if ~isfield(gcs,keys{i}) || ~isfield(uav,keys{i})
            error('rf:MissingPositionField','Missing position field: %s',keys{i});
        end
    end
    if isfield(rfSpec,'distance_m')
        error('rf:RangeMustComeFromGeometry', ...
            'Specify geodetic positions only, not a second distance.');
    end

    [az,el,horizontal_m,slant_m,enu_m] = geodeticToAzEl( ...
        gcs.latitude_deg,gcs.longitude_deg,gcs.heightEllipsoid_m, ...
        uav.latitude_deg,uav.longitude_deg,uav.heightEllipsoid_m);
    if slant_m <= 0
        error('rf:UndefinedLinkDistance', ...
            'Coincident positions cannot define a free-space path.');
    end
    p = rfSpec;
    p.distance_m = slant_m;
    report = struct('azimuth_deg',az,'elevation_deg',el, ...
        'horizontalRange_m',horizontal_m,'slantRange_m',slant_m, ...
        'enu_m',enu_m,'link',freeSpaceLinkBudget(p));
end


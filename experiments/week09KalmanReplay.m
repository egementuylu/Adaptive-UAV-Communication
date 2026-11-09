function rows=week09KalmanReplay
%WEEK09KALMANREPLAY Frozen analytical fixtures; no scored performance claim.
    [obs,dec]=week09BaselineReplay;
    root=fileparts(fileparts(mfilename('fullpath')));
    cfg=jsondecode(fileread(fullfile(root,'config','week09_prediction_design.json')));
    s=cfg.kalman; s.initialVelocity_m_s=s.initialVelocity_m_s(:); rows=struct([]);
    for id=["hand","irregular","stationary","empty"]
        a=obs(obs.caseID==id,:); d=dec.decisionTime_s(dec.caseID==id);
        o=causalKalmanPosition(a.measurementTime_s,a.arrivalTime_s,[a.E a.N a.U],d,s);
        for k=1:numel(d)
            row=struct('caseID',char(id),'decisionTime_s',d(k),'available',o.available(k), ...
                'velocityInitialized',o.velocityInitialized(k),'latestObservationIndex',o.latestObservationIndex(k), ...
                'measurementTime_s',o.measurementTime_s(k),'positionAge_s',o.positionAge_s(k), ...
                'positionEnu_m',o.positionEnu_m(k,:),'velocityEnu_m_s',o.velocityEnu_m_s(k,:), ...
                'covariance',o.covariance(:,:,k));
            rows=[rows;row]; %#ok<AGROW>
        end
    end
end

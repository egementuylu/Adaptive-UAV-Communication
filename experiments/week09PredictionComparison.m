function [observations,decisions,rows]=week09PredictionComparison(outputDivisor,videoMutation)
% Frozen W9-PREDICTION-COMPARISON-V1. Optional diagnostics are not new scores.
    if nargin<1, outputDivisor=10; end
    if nargin<2, videoMutation=false; end
    assert(isscalar(outputDivisor) && any(outputDivisor==[10 20]),'Frozen output grids only.');
    assert(islogical(videoMutation) && isscalar(videoMutation),'Logical diagnostic required.');
    root=fileparts(fileparts(mfilename('fullpath')));
    cfg=jsondecode(fileread(fullfile(root,'config','week09_prediction_design.json')));
    cfg.kalman.initialVelocity_m_s=cfg.kalman.initialVelocity_m_s(:);
    if videoMutation, cfg.video.pattern.peakGain_dBi=cfg.video.pattern.peakGain_dBi+3; end
    clocks=(0:100)'/5; outputs=(0:20*outputDivisor)'/outputDivisor;
    names=["stationary","cv","maneuver","dropout"]; methods=["hold","cv","kalman"];
    observations=table; decisions=table; rows=table;
    covNames={}; for i=1:6, for j=i:6, covNames{end+1}=sprintf('P%d%d',i,j); end, end %#ok<AGROW>
    for name=names
        idx=(0:20)'; if name=="dropout", idx(idx>=8 & idx<=11)=[]; end
        mt=double(idx); at=mt+.25+.05*mod(idx,3);
        z=truth(name,mt)+[2*sin(.7*idx),cos(.4*idx),.5*sin(.3*idx)];
        observations=[observations;table(repmat(name,numel(mt),1),idx,mt,at,z(:,1),z(:,2),z(:,3), ...
            'VariableNames',{'caseID','index','measurementTime_s','arrivalTime_s','E','N','U'})]; %#ok<AGROW>
        baseline=causalPositionBaseline(mt,at,z,clocks);
        kalman=causalKalmanPosition(mt,at,z,clocks,cfg.kalman);
        actual=truth(name,clocks); path=truth(name,outputs);
        [trueAz,trueEl,range]=geometry(path);
        for method=methods
            o=baseline; covariance=nan(6,6,numel(clocks)); velocity=nan(numel(clocks),3);
            if method=="kalman"
                o=kalman; estimate=o.positionEnu_m; velocity=o.velocityEnu_m_s; covariance=o.covariance;
            elseif method=="cv"
                estimate=o.cvEnu_m;
                for k=find(o.available)'
                    j=o.latestObservationIndex(k); velocity(k,:)=0;
                    if j>=2, velocity(k,:)=(z(j,:)-z(j-1,:))/(mt(j)-mt(j-1)); end
                end
            else
                estimate=o.heldEnu_m;
            end
            err=nan(numel(clocks),1); angle=err;
            for k=find(o.available)'
                err(k)=norm(estimate(k,:)-actual(k,:));
                angle(k)=separation(estimate(k,:),actual(k,:));
            end
            flat=nan(numel(clocks),21); column=0;
            for i=1:6, for j=i:6, column=column+1; flat(:,column)=reshape(covariance(i,j,:),[],1); end, end
            values=[clocks,double(o.available),double(o.velocityInitialized),o.latestObservationIndex, ...
                o.measurementTime_s,o.positionAge_s,actual,estimate,velocity,err,angle,flat];
            tab=array2table(values,'VariableNames',[{'decisionTime_s','available','velocityInitialized', ...
                'latestObservationIndex','measurementTime_s','positionAge_s','truthE','truthN','truthU', ...
                'estimateE','estimateN','estimateU','velocityE','velocityN','velocityU', ...
                'positionError_m','losSeparation_deg'},covNames]);
            tab=addvars(tab,repmat(name,height(tab),1),repmat(method,height(tab),1), ...
                'Before',1,'NewVariableNames',{'caseID','method'});
            decisions=[decisions;tab]; %#ok<AGROW>
            ok=o.available; [az,el,~]=geometry(estimate(ok,:));
            assert(all(isfinite(az)) && all(isfinite(el)),'Unavailable command geometry.');
            tracker=cfg.tracker; tracker.commandTime_s=clocks(ok);
            tracker.commandAz_deg=az; tracker.commandEl_deg=el;
            result=simulateCommonTrackerLinks(outputs,trueAz,trueEl,range,tracker,cfg.telemetry,cfg.video);
            poseError=zeros(numel(outputs),1);
            for k=1:numel(outputs)
                poseError(k)=separation(path(k,:),direction(result.pan_deg(k),result.tilt_deg(k)));
            end
            for link=["telemetry","video"]
                q=result.(char(link));
                values=[outputs,trueAz,trueEl,range,result.pan_deg,result.tilt_deg, ...
                    result.motorPanUnwrapped_deg,result.motorTilt_deg,result.outputPanUnwrapped_deg, ...
                    result.commandAge_s,double(result.keyholeActive),poseError, ...
                    q.gain_dBi,q.attenuation_dB,q.pathLoss_dB,q.rxPower_dBm];
                tab=array2table(values,'VariableNames',{'time_s','truthAz_deg','truthEl_deg','range_m', ...
                    'pan_deg','tilt_deg','motorPanUnwrapped_deg','motorTilt_deg','outputPanUnwrapped_deg', ...
                    'commandAge_s','keyholeActive','poseError_deg','gain_dBi','attenuation_dB','pathLoss_dB','rxPower_dBm'});
                tab=addvars(tab,repmat(name,height(tab),1),repmat(method,height(tab),1),repmat(link,height(tab),1), ...
                    'Before',1,'NewVariableNames',{'caseID','method','link'});
                rows=[rows;tab]; %#ok<AGROW>
            end
        end
    end
end
function p=truth(name,t)
    if name=="stationary", p=[1000+0*t,200+0*t,100+0*t];
    elseif name=="maneuver", p=[1000+8*t+.4*t.^2,200-3*t,100+.2*t.^2];
    else, p=[1000+10*t,200-2*t,100+t]; end
end
function [az,el,r]=geometry(p)
    n=size(p,1); az=zeros(n,1); el=az; r=az;
    for k=1:n, [az(k),el(k),~,r(k)]=enuToAzEl(p(k,1),p(k,2),p(k,3)); end
end
function u=direction(a,e)
    u=[sind(a)*cosd(e),cosd(a)*cosd(e),sind(e)];
end
function a=separation(u,v)
    u=u/norm(u); v=v/norm(v); a=atan2d(norm(cross(u,v)),dot(u,v));
end

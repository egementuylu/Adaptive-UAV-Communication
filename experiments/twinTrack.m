function [track,peak_s,id]=twinTrack(twin,windowName,trackDir,duration_s)
%TWINTRACK Station-relative truth for one twin scenario (W14-TWIN-V1).
%
% Real windows (B0_*, B1_*) are read from the coordinate tables written by
%   scripts/week13_extract_trajectory.py OUTSIDE the repository
%   (<trackDir>/<log>_track.csv and <log>_summary.json, never committed).
%   The window starts on the frozen Week13 start sample (config windows).
% Synthetic windows (SYN_*) are generated here at 5 Hz, like the logs:
%   orbit: E = R sin(wt), N = R cos(wt), U = h, w = v/R
%   line : E = start + v t, N = offset, U = h  (passes the station at
%          E = 0 when offset = 0: straight overhead)
%
% Outputs
%   track   struct of columns t_s (from 0), E_m, N_m, U_m [s, m]
%   peak_s  window-relative time of the peak azimuth rate (real: from the
%           frozen config; synthetic: NaN, scenarios give the start)
%   id      struct with log, track (SHA-256 of the table; "" if synthetic)
%           and start_s
    w=duration_s;
    if isfield(twin.synthetic,windowName)
        g=twin.synthetic.(windowName); t=(0:0.2:w+1)';
        switch g.type
            case "orbit"
                om=g.speed_m_s/g.radius_m;
                track=struct('t_s',t,'E_m',g.radius_m*sin(om*t),'N_m',g.radius_m*cos(om*t),'U_m',g.height_m+0*t);
            case "line"
                track=struct('t_s',t,'E_m',g.start_m+g.speed_m_s*t,'N_m',g.offset_m+0*t,'U_m',g.height_m+0*t);
            otherwise
                error('week14:InvalidInput','Unknown synthetic type.');
        end
        peak_s=NaN; id=struct('log',"",'track',"",'start_s',0);
        return
    end
    win=twin.windows.(windowName);
    assert(strlength(string(trackDir))>0,'week14:NoTrackDir', ...
        'Real windows need the coordinate tables (trackDir), kept outside the repository.');
    S=jsondecode(fileread(fullfile(trackDir,win.log+"_summary.json")));
    T=readtable(fullfile(trackDir,win.log+"_track.csv"));
    s=T.time_s(find(T.time_s<=win.start_s+1e-5,1,'last'));
    assert(abs(s-win.start_s)<=1e-5,'week14:StartMismatch','Window start is not the frozen Week13 sample.');
    k=T.time_s>=s & T.time_s<=s+w+0.5;
    assert(T.time_s(find(k,1,'last'))>=s+w-1e-6,'week14:ShortWindow','Track does not cover the window.');
    track=struct('t_s',T.time_s(k)-s,'E_m',T.E_m(k),'N_m',T.N_m(k),'U_m',T.U_m(k));
    peak_s=win.peakAzRate_s;
    id=struct('log',string(S.log.sha256),'track',string(S.track.sha256),'start_s',s);
end

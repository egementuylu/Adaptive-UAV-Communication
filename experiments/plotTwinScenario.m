function plotTwinScenario(T,s,file)
%PLOTTWINSCENARIO Four-panel quick look of one twin scenario, saved as PNG.
%   1 position age [s] with the outage shaded
%   2 pointing attenuation of the video dish and the telemetry Yagi [dB]
%   3 video capacity, adaptive rate and fixed 3 Mbit/s [Mbit/s]
%   4 LQE score of both links (0..1, GOOD/BAD thresholds of Week10)
% Plotting only: no value is computed here that is not in T.timeline.
    L=T.timeline; t=L.t_s;
    f=figure('Visible','off','Color','w','Position',[100 100 900 900]);
    c=onCleanup(@()close(f));
    tl=tiledlayout(f,4,1,'TileSpacing','compact');
    title(tl,sprintf('%s: %s',s.id,s.story),'Interpreter','none','FontSize',10);

    ax=nexttile(tl); plot(ax,t,L.positionAge_s,'k'); grid(ax,'on');
    ylabel(ax,'position age [s]');
    shadeOutage(ax,T);

    ax=nexttile(tl); h=plot(ax,t,L.videoAttenuation_dB,'b',t,L.telemetryAttenuation_dB,'r'); grid(ax,'on');
    ylabel(ax,'pointing loss [dB]'); legend(ax,h,{'video 5 GHz dish','telemetry Yagi'},'Location','best');
    shadeOutage(ax,T);

    ax=nexttile(tl);
    h1=plot(ax,t,L.capacity_bps/1e6,'Color',[.5 .5 .5]); hold(ax,'on');
    h2=yline(ax,3,'r--','LineWidth',1.5); h3=stairs(ax,t,L.adaptiveRate_bps/1e6,'b');
    grid(ax,'on'); ylabel(ax,'Mbit/s'); ylim(ax,[0 60]);
    legend(ax,[h1 h3 h2],{'capacity','adaptive payload','fixed 3 Mbit/s'},'Location','east');

    ax=nexttile(tl);
    h=plot(ax,t,L.telemetryLqeScore,'r',t,L.videoLqeScore,'b'); hold(ax,'on');
    yline(ax,0.75,'k:','GOOD'); yline(ax,0.35,'k:','BAD'); ylim(ax,[0 1.05]); grid(ax,'on');
    ylabel(ax,'LQE score'); xlabel(ax,'time in window [s]');
    legend(ax,h,{'telemetry','video'},'Location','southwest');
    exportgraphics(f,file,'Resolution',110);
end

function shadeOutage(ax,T)
    a=T.outage; if a(2)<=0, return; end
    yl=ylim(ax); hold(ax,'on');
    patch(ax,[a(1) a(1)+a(2) a(1)+a(2) a(1)],[yl(1) yl(1) yl(2) yl(2)],[1 .85 .85], ...
        'EdgeColor','none','FaceAlpha',0.5,'HandleVisibility','off');
    ylim(ax,yl);
end

function [cfg,twin,opt]=twinConfiguration(cfg,twin,name,opt)
%TWINCONFIGURATION Apply one system configuration of the twin design (V2).
%
% Purpose
%   The twin compares two ground/air set-ups on the same chain:
%     "proposed"  RFD900x + 6 dBi Yagi and 23 dBi LiteBeam on the common
%                 tracker (identical to W14-TWIN-V1; nothing is changed)
%     "legacy"    the old competition system (CP W14 002, owner 2026-11-25):
%                 RFD868x stock antennas at both ends (omni, no pointing
%                 loss), LiteBeam turned by hand, Foxeer Lollipop 2.6 dBi
%     "legacy_manual" (V3, CP W14 003): "legacy" plus a realistic hand
%                 operator: loses sight of the UAV beyond a visual range,
%                 then aims on spoken GCS directions; hand wobble
%   A configuration only REPLACES input values listed in the design file;
%   no equation changes. Fields not listed keep the frozen Week13/14 values.
%   "base": a configuration may name another one that is applied first.
%
% Inputs / outputs
%   cfg   Week13 interaction design (+ cfg.week12)   -> overridden copy
%   twin  Week14 twin design (+ twin.lqe)            -> overridden copy
%   name  "proposed" | "legacy" (or a V1 design without configurations)
%   opt   week13InteractionRun options               -> overridden copy
%
% Legacy model of the hand-turned dish (all ASSUMED, see the config):
%   the operator sees the UAV (true position: noise 0, no outage effect),
%   reacts after observationLatency_s, turns at the given pan/tilt rates,
%   no backlash, no command latency. In the chain this is exactly the
%   "hold" predictor fed with noiseless, uninterrupted observations.
    name=string(name);
    if ~isfield(twin,'configurations') || name=="proposed"
        return                                   % V1 / proposed: unchanged
    end
    assert(isfield(twin.configurations,name),'week14:InvalidInput', ...
        'Unknown twin configuration "%s".',name);
    c=twin.configurations.(name);
    if isfield(c,'base')                 % V3: start from another configuration
        assert(string(c.base)~=name,'week14:InvalidInput','A configuration cannot be its own base.');
        [cfg,twin,opt]=twinConfiguration(cfg,twin,c.base,opt);
    end
    if isfield(c,'telemetryLink')        % RF values of the telemetry link
        twin.telemetryLink=overlay(twin.telemetryLink,c.telemetryLink);
    end
    if isfield(c,'telemetryGroundPattern')   % ground telemetry antenna
        cfg.telemetry.groundPattern=overlay(cfg.telemetry.groundPattern,c.telemetryGroundPattern);
    end
    if isfield(c,'videoRf')              % air video antenna
        cfg.video.rf=overlay(cfg.video.rf,c.videoRf);
    end
    if isfield(c,'tracker')              % what turns the antennas
        t=c.tracker;
        cfg.tracker.panRate_deg_s=t.panRate_deg_s;
        cfg.tracker.tiltRate_deg_s=t.tiltRate_deg_s;
        cfg.tracker.backlash.panHalfWidth_deg=t.panHalfWidth_deg;
        cfg.tracker.backlash.tiltHalfWidth_deg=t.tiltHalfWidth_deg;
    end
    if isfield(c,'options')              % how the pointing source behaves
        opt=overlay(opt,c.options);
        opt.predictor=string(opt.predictor);
    end
    if isfield(c,'operator')             % V3: the dish is aimed by a person
        base=struct(); if isfield(opt,'operator'), base=opt.operator; end   % V7.4: a derived
        opt.operator=overlay(base,c.operator);                              % configuration adds to its base operator
    end
end

function s=overlay(s,o)
% copy every numeric/string field of o onto s; descriptive "...Class",
% "class" and "description" texts are documentation, not inputs
    f=fieldnames(o);
    for k=1:numel(f)
        if endsWith(f{k},'Class') || any(strcmp(f{k},{'class','description'})), continue; end
        s.(f{k})=o.(f{k});
    end
end

function cfg=twinDesignOverrides(cfg,twin)
%TWINDESIGNOVERRIDES Apply a twin design's "overrides" to the Week13 design.
%
% Purpose
%   From W14-TWIN-V4 (CP TWIN 004 Stage 1) a twin design may correct input
%   values of the inherited Week13 interaction design for EVERY system
%   configuration: e.g. the video PHY rate table (1 spatial stream), the
%   ground Yagi pattern floor (datasheet F/B) and the keyhole pan-hold
%   elevation. The overrides are applied once, before twinConfiguration, so
%   a configuration can still replace a value (legacy: omni telemetry
%   antenna with maxAtten 0).
%
% Inputs
%   cfg   decoded config/week13_interaction_design.json (+ cfg.week12)
%   twin  decoded twin design; designs without an "overrides" block (V1–V3)
%         return cfg unchanged
% Output
%   cfg   copy with every overridden leaf replaced
%
% Rules (no equation changes, only input values)
%   * the override tree mirrors cfg: a struct field descends, any other
%     value replaces the leaf;
%   * descriptive fields ("description", "class", "...Class") are
%     documentation and are not copied;
%   * an override may only replace a field that already exists in cfg, so a
%     typo cannot silently add an unused input (error week14:InvalidInput);
%   * a numeric leaf must keep its size class (scalar stays scalar, a
%     vector keeps its length) so tables like phyRate_bps stay aligned with
%     the sensitivity table.
%
% Validation: tests/unit/test_twin_v4.m; scripts/week14_twin_audit.py applies
%   the same overrides independently before it re-derives capacities.
    if ~isfield(twin,'overrides'), return; end
    cfg=apply(cfg,twin.overrides,"cfg");
end

function s=apply(s,o,where)
    f=fieldnames(o);
    for k=1:numel(f)
        name=f{k};
        if endsWith(name,'Class') || any(strcmp(name,{'class','description'})), continue; end
        assert(isfield(s,name),'week14:InvalidInput', ...
            'Override %s.%s does not exist in the inherited design.',where,name);
        v=o.(name);
        if isstruct(v)
            assert(isstruct(s.(name)),'week14:InvalidInput','Override %s.%s must be a value, not a section.',where,name);
            s.(name)=apply(s.(name),v,where+"."+name);
        else
            assert(~isstruct(s.(name)),'week14:InvalidInput','Override %s.%s replaces a section by a value.',where,name);
            if isnumeric(s.(name))
                assert(isnumeric(v) && numel(v)==numel(s.(name)),'week14:InvalidInput', ...
                    'Override %s.%s must keep %d numeric value(s).',where,name,numel(s.(name)));
                v=reshape(v,size(s.(name)));
            end
            s.(name)=v;
        end
    end
end

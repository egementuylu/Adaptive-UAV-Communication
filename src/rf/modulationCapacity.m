function out=modulationCapacity(rxPower_dBm,table)
%MODULATIONCAPACITY Video service capacity from received power (CP W13 001, option A).
%
% Purpose
%   Map the 5 GHz received power to the highest modulation the receiver can
%   decode and turn its PHY rate into a usable service capacity.
%
% Theory
%   threshold_k = sensitivity_k + sensitivityOffset_dB          [dBm]
%   k*          = highest k with rxPower >= threshold_k
%   capacity    = macEfficiency * phyRate_k*                    [bit/s]
%   Below the lowest threshold the link carries nothing (capacity 0).
%   A step function: the radio changes modulation, it does not slide.
%
% Inputs
%   rxPower_dBm  column [dBm]; NaN = no valid geometry (capacity NaN)
%   table        struct: sensitivity_dBm (column, strictly increasing,
%                matching phyRate_bps), phyRate_bps (column [bit/s],
%                strictly increasing), sensitivityOffset_dB [dB],
%                macEfficiency (0..1]
%
% Outputs (columns)
%   capacity_bps [bit/s], modulationIndex (0 = below lowest threshold,
%   NaN when rxPower is NaN), margin_dB (rxPower - threshold of the chosen
%   modulation; rxPower - lowest threshold when none is met)
%
% Assumptions (config/week13_interaction_design.json)
%   Sensitivities DATASHEET (LBE-5AC-Gen2, +-2 dB, channel width not stated);
%   offset -3 dB for the 10 MHz channel ASSUMED; PHY rates LITERATURE
%   (IEEE 802.11ac VHT 20 MHz, 1 SS, 800 ns GI, equal to 10 MHz x 2 SS;
%   from twin V4, CP TWIN 004, the table is 10 MHz x 1 SS because the
%   Bullet AC has a single antenna connector, see week14_twin_design_v4);
%   MAC efficiency ASSUMED. Not validated against airOS capacity readings.
% Validation: tests/unit/test_modulation_capacity.m and the Python replay.
    s=table.sensitivity_dBm; r=table.phyRate_bps;
    if ~iscolumn(rxPower_dBm) || ~isa(rxPower_dBm,'double') || any(isinf(rxPower_dBm)) || ...
            ~iscolumn(s) || ~iscolumn(r) || numel(s)~=numel(r) || isempty(s) || ...
            any(~isfinite([s;r])) || any(diff(s)<=0) || any(diff(r)<=0) || any(r<=0) || ...
            ~isscalar(table.sensitivityOffset_dB) || ~isfinite(table.sensitivityOffset_dB) || ...
            ~isscalar(table.macEfficiency) || ~(table.macEfficiency>0 && table.macEfficiency<=1)
        error('week13:InvalidInput','Invalid received power or modulation table.');
    end
    threshold=s+table.sensitivityOffset_dB;
    n=numel(rxPower_dBm);
    out=struct('capacity_bps',NaN(n,1),'modulationIndex',NaN(n,1),'margin_dB',NaN(n,1));
    for k=1:n
        p=rxPower_dBm(k);
        if isnan(p), continue; end
        j=find(p>=threshold,1,'last');          % highest decodable modulation
        if isempty(j)
            out.capacity_bps(k)=0; out.modulationIndex(k)=0;
            out.margin_dB(k)=p-threshold(1);
        else
            out.capacity_bps(k)=table.macEfficiency*r(j);
            out.modulationIndex(k)=j; out.margin_dB(k)=p-threshold(j);
        end
    end
end

function p=telemetryDeliveryProbability(margin_dB,width_dB)
%TELEMETRYDELIVERYPROBABILITY Chance that one telemetry packet arrives (CP TWIN 004, 2d).
%
% Purpose
%   The closed telemetry loop needs, for each GPS fix, the probability that
%   its packet reaches the ground station. Above the receiver threshold
%   (margin > 0) almost every packet arrives; below it almost none does;
%   around 0 dB the packet error rate changes over a few dB.
%
% Theory
%   p = 1 / (1 + exp(-margin/width))       logistic in the link margin
%   margin = Prx - receiver threshold [dB] (RFD900x: -96 dBm @ 200 kbit/s,
%   DATASHEET). p(0) = 0.5, p(+3w) = 0.95, p(-3w) = 0.05.
%   The logistic shape and its width are ASSUMED (no measured PER curve of
%   the RFD900x at the project's air rate); NaN margin (no valid geometry)
%   gives p = 0.
%
% Inputs
%   margin_dB  link margin [dB] (any size; NaN allowed)
%   width_dB   transition width w [dB] > 0
% Output
%   p          same size as margin_dB, in [0, 1]
%
% Validation: tests/unit/test_telemetry_loop.m (hand values, monotone, NaN).
    arguments
        margin_dB double {mustBeReal}
        width_dB (1,1) double {mustBeReal,mustBePositive,mustBeFinite}
    end
    p=1./(1+exp(-margin_dB/width_dB));
    p(isnan(margin_dB))=0;
end

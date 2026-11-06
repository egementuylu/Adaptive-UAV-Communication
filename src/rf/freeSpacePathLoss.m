function loss_dB = freeSpacePathLoss(distance_m, frequency_Hz)
%FREESPACEPATHLOSS Ideal isotropic free-space loss (P.525-5 Annex 2.3).
%   distance_m [m], frequency_Hz [Hz], returned loss_dB [dB].
%   L = 20 log10(4*pi*d*f/c); c=299792458 m/s (exact SI).
%   Analytical only: NOT measured, calibrated or a near-field model.
    arguments
        distance_m   (1,1) double {mustBeReal, mustBeFinite, mustBePositive}
        frequency_Hz (1,1) double {mustBeReal, mustBeFinite, mustBePositive}
    end
    c_mps = 299792458; % [m/s]
    loss_dB = 20*(log10(4*pi)+log10(distance_m)+ ...
        log10(frequency_Hz)-log10(c_mps));
end


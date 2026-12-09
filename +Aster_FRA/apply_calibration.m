%APPLY_CALIBRATION  Apply frequency-dependent calibration to |Z| and phase.
%
%   [Res_out, Phi_out, Amp_cal_err, Phi_cal_err] = ...
%       apply_calibration(Range_N, Freq_arr, Res_arr, Phi_arr, ...
%       Calibration_set)
%
%   Corrects measured impedance magnitude and phase using the stored
%   calibration model of the given Aster range, and returns the
%   uncertainty contributed by the calibration itself.
%
%   INPUTS
%       Range_N         - Aster range number (1-6). Calibration data for
%                         this range must exist in the storage.
%       Freq_arr        - Frequency array, [Hz]. Must have the same
%                         number of elements as Res_arr and Phi_arr.
%       Res_arr         - Measured impedance magnitude values, [Ohm].
%       Phi_arr         - Measured phase values, [deg].
%       Calibration_set - (Optional, default []) Pre-loaded calibration
%                         set (array of calibration objects). If empty,
%                         it is loaded from disk via
%                         Aster_calibration.open_storage — note that this
%                         re-reads all calibration files on every call.
%
%   OUTPUTS
%       Res_out     - Corrected magnitude: Res_arr .* Amp_cal, [Ohm].
%       Phi_out     - Corrected phase: Phi_arr - Phi_cal, [deg].
%       Amp_cal_err - Calibration uncertainty of the magnitude
%                     correction (relative units).
%       Phi_cal_err - Calibration uncertainty of the phase correction,
%                     [deg]: fit uncertainty plus 5% of the applied
%                     correction value.
%
%   NOTES
%       * Correction model per frequency is evaluated by the local
%         Calibration_function: it fevals the stored fit objects
%         (Calibration_data.res / .phi) at log10(Freq).
%       * Frequencies above the range limit
%         (Aster_FRA.range_freq_limit, [200 200 200 70 2 0.2] Hz)
%         receive no correction (empty result) — see known limitations.
%       * Scalar uncertainties from the calibration file are expanded
%         to the size of Freq_arr.
%
%   Known limitations (fix plan items 1 and 8)
%       * Without a pre-loaded Calibration_set the calibration files are
%         re-read from disk on every call (inside frequency loops).
%       * The frequency limit check is applied to the whole array at
%         once: a mixed array is silently extrapolated beyond the
%         calibrated band; an all-above-limit array yields empty
%         corrections.
%
%   See also Aster_FRA.do_FRA_result, Aster_FRA.get_instr_errors,
%            Aster_FRA.range_freq_limit, Aster_calibration.open_storage,
%            Aster_calibration.Cal_data_proc.

function [Res_out, Phi_out, Amp_cal_err, Phi_cal_err] = ...
    apply_calibration(Range_N, Freq_arr, Res_arr, Phi_arr, Calibration_set)
arguments
    Range_N
    Freq_arr
    Res_arr
    Phi_arr
    Calibration_set = []
end

N1 = numel(Freq_arr);
N2 = numel(Res_arr);
N3 = numel(Phi_arr);
if N1 ~= N2 || N1 ~= N3 || N2 ~= N3
    error('Freq, Res and Phi arrays must have same size')
end
if N1 > 1
    klog.disp(['Number of data to calibrate: ' num2str(N1)], "debug_full");
end

if isempty(Calibration_set)
    % FIXME: (2) opens file from disk every time
    Calibration_set = Aster_calibration.open_storage();
end
Range_list = [Calibration_set.range];
ind = find(Range_list == Range_N);
if isempty(ind)
    error(['could not find calibration data for range: ' num2str(Range_N)]);
end
Calibration_data = Calibration_set(ind);


[Amp_cal, Amp_err, Phi_cal, Phi_err] = Calibration_function(Calibration_data, ...
    Freq_arr, Range_N);

% FIXME: (3) delete this sections if errors are not scalar anymore
if numel(Amp_err) == 1
    Amp_err = Amp_err*ones(size(Freq_arr));
end
if numel(Phi_err) == 1
    Phi_err = Phi_err*ones(size(Freq_arr));
end


Res_out = Res_arr.*Amp_cal; % "*" is res, "/" is cur amp
Phi_out = Phi_arr - Phi_cal;
Amp_cal_err = Amp_err; % FIXME: (2) maybe +additional error as below for Phi?
Phi_cal_err = Phi_err + 0.05*Phi_cal; % FIXME: (3) magic constant

end



function [Amp, Res_err, Phi, Phi_err] = Calibration_function(Calibration_data, ...
    Freq_arr, Range_N)

freq_log = log10(Freq_arr);

F_LIMIT = Aster_FRA.range_freq_limit(Range_N); % Hz

Res_obj = Calibration_data.res;
Phi_obj = Calibration_data.phi;

Res_err = Calibration_data.res_err;
Phi_err = Calibration_data.phi_err;

if Freq_arr > F_LIMIT*1.0001
    Amp = [];
    Phi = [];
else
    Amp = feval(Res_obj, freq_log);
    Phi = feval(Phi_obj, freq_log);
    Amp = reshape(Amp, 1, numel(Amp));
    Phi = reshape(Phi, 1, numel(Phi));
end

end

















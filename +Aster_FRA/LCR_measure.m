%LCR_MEASURE  Single-point impedance measurement with an external LCR meter.
%
%   [Result, Time_data] = LCR_measure(LCR_type, Gen_freq, ...
%   Gen_Voltage_level, Time_profile)
%
%   Connects to the LCR meter, checks the requested point against the
%   instrument limits, performs the measurement and returns the result
%   in the common Aster_FRA.LCR_result_type format together with wall-clock
%   timestamps. Used for the high-frequency part of a combined sweep and as
%   a source of pre-measurement estimates.
%
%   INPUTS
%       LCR_type         - Aster_FRA_helper.LCR_device_name_type object
%                          (device class name + address).
%       Gen_freq         - Measurement frequency, [Hz].
%       Gen_Voltage_level- Measurement signal amplitude, [V]; clamped to
%                          the instrument amplitude limits.
%       Time_profile     - (Optional, default "common") Measurement speed
%                          profile: "ultra_fast" | "common" | "fine" |
%                          "most_accurate" (passed to
%                          get_R_Phi_with_errors).
%
%   OUTPUTS
%       Result    - Aster_FRA.LCR_result_type object (source "LCR") with
%                   .freq, .gen_amp, .res_abs/.res_abs_err, .phi/.phi_err,
%                   .cap_par; .harm is empty, .r_scale/.range_n/
%                   .current/.voltage/.quality are NaN (not provided by an
%                   LCR meter); .gen_dc = 0 (DC bias not supported yet).
%                   If the requested frequency is outside the instrument
%                   limits, returns an EMPTY LCR_result_type (the point is
%                   skipped) — this is normal behaviour.
%       Time_data - TDFRA_fit_core.Time_data object. start_time is recorded
%                   before opening the connection and end_time after closing
%                   it, so the interval includes connection, measurement and
%                   disconnection. Timestamps are returned even when Result is
%                   empty because the frequency is outside the limits.
%
%   NOTES
%       * The connection is opened and closed on every call
%         (init_connection + delete): a conscious decision, since a
%         repeated call is not guaranteed (see fix plan item 12).
%       * The device class must implement adev_traits.LCR_meter_traits;
%         otherwise an error is raised.
%       * Errors during the measurement delete the device object and are
%         rethrown.
%
%   See also Aster_FRA_helper.LCR_device_name_type,
%            Aster_FRA_helper.check_LCR_avilable,
%            Aster_FRA_helper.LCR_terminate,
%            Aster_FRA_helper.is_LCR_results_valid_as_pre,
%            Aster_FRA.switch_to_LCR, Aster_FRA.LCR_result_type,
%            TDFRA_fit_core.Time_data.

% FIXME: (1) rename function

% FIXME: (1) add new-style VISA connection

% FIXME: (3) add DC bias settings


function [Result, Time_data] = LCR_measure(LCR_type, Gen_freq, Gen_Voltage_level, ...
    Time_profile)
arguments
    LCR_type Aster_FRA_helper.LCR_device_name_type
    Gen_freq double
    Gen_Voltage_level double
    Time_profile string {mustBeMember(Time_profile, ...
        ["ultra_fast", "common", "fine", "most_accurate"])} = "common"
end

Result = Aster_FRA.LCR_result_type.empty();
Time_data = TDFRA_fit_core.Time_data(datetime);

LCR_dev = LCR_type.init_connection();

if ~isa(LCR_dev, "adev_traits.LCR_meter_traits")
    delete(LCR_dev);
    error('Wrong type of LCR dev class, not an LCR_meter_traits')
end

try
    ignore_flag = false;

    Limits = LCR_dev.get_max_amp_and_freq();

    Min_amp = Limits.amp_min;
    Max_amp = Limits.amp_max;
    Min_freq = Limits.freq_min;
    Max_freq = Limits.freq_max;

    if Gen_freq < Min_freq || Gen_freq > Max_freq
        ignore_flag = true;
    end

    if Gen_Voltage_level > Max_amp
        Gen_Voltage_level = Max_amp;
    end

    if Gen_Voltage_level < Min_amp
        Gen_Voltage_level = Min_amp;
    end

    if ~ignore_flag
        Gen_Voltage_level = LCR_dev.set_amplitude(Gen_Voltage_level);
        Gen_freq = LCR_dev.set_freq(Gen_freq);
        [R_abs, Phi_deg, R_abs_err, Phi_deg_err] = ...
            LCR_dev.get_R_Phi_with_errors(Time_profile);

        Zfull = R_abs*cos(Phi_deg/180*pi) + R_abs*1i*sin(Phi_deg/180*pi);
        [C_par, R_par] = TDFRA_fit_viewer.RC_calc(Zfull, Gen_freq, "parallel");
        

        Result = Aster_FRA.LCR_result_type("LCR");

        Result.freq = Gen_freq;
        Result.gen_amp = Gen_Voltage_level;
        Result.gen_dc = 0; % FIXME: (3) add DC bias settings

        Result.res_abs = R_abs;
        Result.res_abs_err = R_abs_err;

        Result.phi = Phi_deg;
        Result.phi_err = Phi_deg_err;

        Result.harm = Aster_FRA.LCR_harm_result_type.empty;

        Result.cap_par = C_par;

        Result.r_scale = NaN; % Only for Aster or some other I2V converter
        Result.range_n = NaN; % -- same --

        % NOTE: if you want to set this fields it must be queried 
        % from LCR dev
        Result.current = NaN;
        Result.current_error = NaN;
        Result.voltage = NaN;
        Result.voltage_error = NaN;

        Result.quality = NaN; % FIXME: (2) use it somehow

    end

catch err
    delete(LCR_dev);
    rethrow(err);
end

delete(LCR_dev);
Time_data.end_time = datetime;

end









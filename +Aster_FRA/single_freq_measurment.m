%SINGLE_FREQ_MEASURMENT  Full single-frequency impedance measurement cycle.
%
%   [Fit_Result, Extra_data, Misc_data] = single_freq_measurment(Resources, ...
%       Aster_addr, Gen_freq, Gen_Voltage_level, DC_bias, Harm_num, Zest, ...
%       Time_profile, Fig_or_ax, Fixed_range, Self_cal_mode, Noisy_env, ...
%       Dev_handles)
%
%   Performs a complete measurement at one frequency: acquisition with
%   autoranging (Aster_FRA.measure), sine fitting of both channels,
%   quality scoring, result calculation (Aster_FRA.do_FRA_result) and
%   final plotting. This is the main entry point used by the frequency
%   sweep scripts.
%
%   INPUTS
%       Resources           - Struct with GUI resource handles
%                             (.stop_button, .range_ind, .underrange_ind)
%                             and optional temperature resources
%                             (.temp_controller, .temp_indicator); see
%                             Aster_FRA.measure.
%       Aster_addr          - Address of the Aster instrument (COM port
%                             number on Windows, device path on Linux).
%       Gen_freq            - Generator frequency (Hz).
%       Gen_Voltage_level   - Generator amplitude (V).
%       DC_bias             - Generator DC offset (V). Currently not used
%                             by the measurement itself, only stored in
%                             the result.
%       Harm_num            - Harmonic numbers to include in the fit model
%                             ([] fits the fundamental only).
%       Zest                - Impedance estimate, struct with fields
%                             .type ("res"|"cap") and .value; used for
%                             initial range forecasting.
%       Time_profile        - "ultra_fast" | "common" | "fine" |
%                             "most_accurate".
%       Fig_or_ax           - Figure or 1x2 axes array for plotting; if
%                             two valid axes are found, both channels are
%                             plotted after fitting.
%       Fixed_range         - Range number (1-6) to force a fixed range,
%                             or [] for autoranging (see Aster_FRA.measure).
%       Self_cal_mode       - Logical, debug self-calibration mode of the
%                             instrument (see Aster_FRA.measure).
%       Noisy_env           - Logical, noisy environment flag: enables the
%                             power-line filter for this measurement.
%       Dev_handles         - (Optional, default []) Struct with fields
%                             .aster and .gen holding pre-initialized
%                             device objects ("no init" mode, see
%                             Aster_FRA.measure).
%
%   OUTPUTS
%       Fit_Result          - Aster_FRA.LCR_result_type object with the
%                             final impedance result (see
%                             Aster_FRA.do_FRA_result). Additionally set
%                             here: .gen_amp, .gen_dc (generator settings)
%                             and .quality (0-100 data quality score).
%                             Empty LCR_result_type if the measurement or
%                             the fit failed.
%       Extra_data          - Aster_FRA.LCR_extra_data_type object:
%           .freq                - Measurement frequency (Hz).
%           .ch_data_1/.ch_data_2 - Acquired data of both channels.
%           .result_1/.result_2  - Fit result structures of both channels
%                                  (TDFRA_fit_core.Result_type).
%           .residuals_1/.residuals_2 - Fit residuals.
%           .score               - Sub-struct: .score_1, .score_2 (channel
%                                  quality scores), .best_flag,
%                                  .max_score (see
%                                  TDFRA_fit_viewer.score_calc).
%           .DEBUG               - Legacy debug data of both fits.
%           .used_ranges         - All ranges tried during autoranging.
%           .aster_range         - Range of the final acquisition.
%       Misc_data           - TDFRA_fit_core.Misc_data object containing
%                             timestamps and temperature samples from the
%                             final acquisition attempt. Empty when
%                             Aster_FRA.measure raises an error. If fitting
%                             fails after successful acquisition, Misc_data
%                             remains available even when Fit_Result is empty.
%
%   NOTES
%       * Internal constants: harmonic profile is fixed to "common"; the
%         maximum number of fit points is 50e3.
%       * Noisy_env is passed directly as the power-line filter flag.
%       * Error policy: any error inside Aster_FRA.measure is caught,
%         printed (Aster_FRA_helper.print_error_msg) and the function
%         returns empty outputs, so that a frequency sweep continues after
%         a failed point.
%       * Exit_flag == 40 (user stop) raises an error
%         ('The program has been terminated by the user.') — temporary
%         solution for aborting the whole sweep.
%       * The data quality score is a weighted combination of the channel
%         scores (CH1 weight 1, CH2 weight 2), squared and expressed in
%         percent with 0.1 resolution.
%       * do_FRA_result is called without the measured R_Scale, so the
%         nominal scale value of the range is used (known limitation).
%
%   See also Aster_FRA.measure, Aster_FRA.do_FRA_result,
%            Aster_FRA.LCR_result_type, Aster_FRA.LCR_extra_data_type,
%            TDFRA_fit_core.fit_two_channels, TDFRA_fit_viewer.score_calc,
%            TDFRA_fit_gui.init_gather_axes, TDFRA_fit_core.Misc_data.

function [Fit_Result, Extra_data, Misc_data] = single_freq_measurment(Resources, ...
    Aster_addr, Gen_freq, Gen_Voltage_level, DC_bias, Harm_num, Zest, Time_profile, ...
    Fig_or_ax, Fixed_range, Self_cal_mode, Noisy_env, Dev_handles)
arguments
    Resources
    Aster_addr
    Gen_freq
    Gen_Voltage_level
    DC_bias
    Harm_num
    Zest
    Time_profile, ...
    Fig_or_ax
    Fixed_range
    Self_cal_mode
    Noisy_env
    Dev_handles = [] % NOTE: if Aster and Gen are inited before
end

%--------------------------------
Freq = Gen_freq;
Gen_Offset_level = DC_bias; % [V] % FIXME: unused
Harm_profile = "common"; % "common", "most_accurate"
Use_power_line_filter = Noisy_env; % FIXME: must be an argument
% FIXME: use Noisy_env to extend gathering time until power line filter is
% applied
%--------------------------------

Settings.amp = Gen_Voltage_level;
Settings.freq = Gen_freq;
Settings.dc = Gen_Offset_level;
Settings.harm_num = Harm_num;
Settings.time_profile = Time_profile;
Settings.harm_profile = Harm_profile;
Settings.use_power_line_filter = Use_power_line_filter;

% Measurement part
try
[Exit_flag, Ch_data_1, Ch_data_2, R_Scale, Accuracy_conf, ...
    Used_ranges, Aster_range, Misc_data] = Aster_FRA.measure(Resources, Aster_addr, ...
    Settings, Fig_or_ax, Zest, Fixed_range, Self_cal_mode, Dev_handles);
catch ERR
    Fit_Result = Aster_FRA.LCR_result_type.empty;
    Extra_data = Aster_FRA.LCR_extra_data_type.empty;
    Misc_data = TDFRA_fit_core.Misc_data.empty;
    Aster_FRA_helper.print_error_msg(ERR, "Aster_FRA.measure");
    return
end

klog.warning(['>>>>>> Exit_flag: ' num2str(Exit_flag) ' >>>>>>>>'], 'debug_light');

if Exit_flag == 40
    % FIXME: (2) debug way to finish by stop button
    error('The program has been terminated by the user.')
end

% Fitting part
Period_counter = Ch_data_1.period_counter;

[Properties_1, Properties_2] = TDFRA_fit_core.get_fit_props(Period_counter);

% FIXME: (3) get from settings (but settings do not belong to Aster_FRA)
Max_points = 50e3;

[Result_1, Residuals_1, DEBUG_1, Result_2, Residuals_2, DEBUG_2] = ...
    TDFRA_fit_core.fit_two_channels(Ch_data_1, Ch_data_2, Properties_1, Properties_2, ...
    Harm_num, Max_points);

[Score_1, Score_2, Best_flag, Max_score] = ...
    TDFRA_fit_viewer.score_calc(Result_1, Result_2, Accuracy_conf);

klog.disp([newline 'Scores:' newline 'Ch1: ' num2str(Score_1) newline ...
    'Ch2: ' num2str(Score_2) newline], "common")

% Final plot part
Axes_arr = TDFRA_fit_gui.init_gather_axes(Fig_or_ax);
if numel(Axes_arr) == 2 && all(isvalid(Axes_arr))
    style_num = 2;

    Ax1 = Axes_arr(1);
    Ax2 = Axes_arr(2);

    TDFRA_fit_viewer.data_gather_plot(Ax1, Ch_data_1.time, Ch_data_1.voltage, ...
        Ch_data_1.outliers_range, Result_1, style_num);
    xlabel('t, s', 'Parent', Ax1)
    ylabel('V1, V', 'Parent', Ax1)

    TDFRA_fit_viewer.data_gather_plot(Ax2, Ch_data_2.time, Ch_data_2.voltage, ...
        Ch_data_2.outliers_range, Result_2, style_num);
    xlabel('t, s', 'Parent', Ax2);
    ylabel('V2, V', 'Parent', Ax2);

    drawnow
end

Data_quality = calc_data_quality(Score_1, Score_2, Max_score);

% FIXME: use debug function to show results
if ~isempty(Result_1) && ~isempty(Result_2)
    Fit_Result = Aster_FRA.do_FRA_result(Result_1, Result_2, Freq, Aster_range);
    Fit_Result.gen_amp = Gen_Voltage_level; % NOTE set values of voltage level
    Fit_Result.gen_dc = DC_bias; % NOTE: set value of DC bias level
    Fit_Result.quality = Data_quality;
else
    Fit_Result = Aster_FRA.LCR_result_type.empty;
end

Extra_data = Aster_FRA.LCR_extra_data_type;
Extra_data.freq = Freq;
Extra_data.ch_data_1 = Ch_data_1;
Extra_data.ch_data_2 = Ch_data_2;
Extra_data.result_1 = Result_1;
Extra_data.result_2 = Result_2;
Extra_data.residuals_1 = Residuals_1;
Extra_data.residuals_2 = Residuals_2;
Extra_data.score.score_1 = Score_1;
Extra_data.score.score_2 = Score_2;
Extra_data.score.best_flag = Best_flag;
Extra_data.score.max_score = Max_score;
Extra_data.DEBUG.DEBUG_1 = DEBUG_1; % FIXME: (2) delete
Extra_data.DEBUG.DEBUG_2 = DEBUG_2; % FIXME: (2) delete
Extra_data.used_ranges = Used_ranges;
Extra_data.aster_range = Aster_range;

end


%CALC_DATA_QUALITY  Combined data quality score of both channels, [%].
%   Weighted mean of the per-channel quality values (CH1 weight 1,
%   CH2 weight 2 — the current channel is more critical), rounded to 0.1.
%   See calc_single_data_quality.
function Data_quality = calc_data_quality(Score_1, Score_2, Max_score)
    % FIXME: magic constants: Ch1_w, Ch2_w
    Ch1_w = 1;
    Ch2_w = 2;
    w_sum = Ch1_w + Ch2_w;
    
    Q1 = calc_single_data_quality(Score_1, Max_score);
    Q2 = calc_single_data_quality(Score_2, Max_score);
    
    Data_quality = Ch1_w/w_sum * Q1 + Ch2_w/w_sum * Q2;
    
    Data_quality = round(Data_quality*1000)/1000;
    Data_quality = Data_quality*100;
end


%CALC_SINGLE_DATA_QUALITY  Per-channel data quality, [0..1].
%   Squared ratio of the channel score to the maximum possible score:
%   (Score/Max_score)^2. Negative scores are clamped to 0.
function Data_quality = calc_single_data_quality(Score, Max_score)
    if Score < 0
        Data_quality = 0;
    else
        Data_quality = (Score./Max_score).^2;
    end
end

















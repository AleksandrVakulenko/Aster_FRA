%PRE_MEASURMENT  Quick two-point measurement for initial impedance estimate.
%
%   Results_arr_PRE = pre_measurment(Resources, Aster_addr, ...
%       Gen_Voltage_level, Ax_arr, Dev_handles)
%
%   Performs two fast single-frequency measurements (1 Hz and 70 Hz)
%   before the main sweep. The results feed the initial impedance model
%   (Aster_FRA.LCR_res_to_Zmodel) used for range forecasting at the
%   first sweep points. Skipped if suitable LCR results already exist
%   (Aster_FRA_helper.is_LCR_results_valid_as_pre).
%
%   INPUTS
%       Resources         - Struct with GUI resource handles (see
%                           Aster_FRA.measure).
%       Aster_addr        - Address of the Aster instrument.
%       Gen_Voltage_level - Generator amplitude for both points, [V].
%       Ax_arr            - 1x2 axes array for plotting (see
%                           Aster_FRA.single_freq_measurment).
%       Dev_handles       - (Optional, default []) Pre-initialized
%                           device handles ("no init" mode, see
%                           Aster_FRA.measure).
%
%   OUTPUTS
%       Results_arr_PRE - 1x2 array of Aster_FRA.LCR_result_type
%                         (results at 1 Hz and 70 Hz; individual entries
%                         may be empty if a point failed).
%
%   NOTES
%       * Fixed settings (magic constants, fix plan item 15): frequencies
%         [1 70] Hz, Harm_num = [1 2 3], Time_profile = "ultra_fast",
%         Zest = 50 kOhm, Noisy_env = true (power-line filter on),
%         Self_cal = false, DC_bias = 0.
%       * Both points go through the full measurement cycle with
%         autoranging (Aster_FRA.single_freq_measurment).
%
%   See also Aster_FRA.single_freq_measurment, Aster_FRA.LCR_res_to_Zmodel,
%            Aster_FRA_helper.is_LCR_results_valid_as_pre.

function Results_arr_PRE = pre_measurment(Resources, Aster_addr, ...
    Gen_Voltage_level, Ax_arr, Dev_handles)
arguments
    Resources
    Aster_addr
    Gen_Voltage_level
    Ax_arr
    Dev_handles = [] % NOTE: if Aster and Gen are inited before
end

    Noisy_env = true;
    Self_cal = false;

    Harm_num = [1 2 3];
    Gen_freq = [1 70];
    DC_bias = 0;
    Time_profile = 'ultra_fast';
    Zest = struct('type', 'res', 'value', 50e3); % FIXME: magic constant
    Fit_Result_1 = Aster_FRA.single_freq_measurment(Resources, Aster_addr, ...
        Gen_freq(1), Gen_Voltage_level, DC_bias, Harm_num, Zest, ...
        Time_profile, Ax_arr, [], Self_cal, Noisy_env, Dev_handles);

    Fit_Result_2 = Aster_FRA.single_freq_measurment(Resources, Aster_addr, ...
        Gen_freq(2), Gen_Voltage_level, DC_bias, Harm_num, Zest, ...
        Time_profile, Ax_arr, [], Self_cal, Noisy_env, Dev_handles);
    
    Results_arr_PRE = [Fit_Result_1 Fit_Result_2];
    
end

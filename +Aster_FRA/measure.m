%MEASURE  Perform a single-frequency two-channel measurement with the Aster FRA.
%
%   [Exit_flag, Ch_data_1, Ch_data_2, R_Scale, Accuracy_conf, ...
%       Used_ranges, Last_used_range, Misc_data] = measure(Resources, ...
%       Aster_addr, Settings, Fig, Zest, Fixed_range, Self_cal_mode, Dev_handles)
%
%   Drives the Aster device through all phases of a measurement at one
%   frequency: device connection, generator setup, ADC configuration,
%   range selection (automatic or fixed), data acquisition with range
%   switching, and device disconnection. Fitting and result calculation
%   are done by the caller (see Aster_FRA.single_freq_measurment).
%
%   INPUTS
%       Resources       - Struct with GUI and temperature resource handles:
%           .stop_button    - Stop button handle (checked in the ranging
%                             loop and during filter-settling waits).
%           .range_ind      - GUI range indicator (updated on each range
%                             switch via set_range).
%           .underrange_ind - Underrange indicator (used by the gathering
%                             loop).
%           .temp_controller- Optional temperature controller passed to the
%                             gathering loop.
%           .temp_indicator - Optional temperature indicator passed to the
%                             gathering loop.
%       Aster_addr      - Address of the Aster instrument (COM port number
%                         on Windows, device path such as "/dev/ttyACM0"
%                         on Linux).
%       Settings        - Struct with measurement settings:
%           .amp                    - Generator amplitude (V).
%           .freq                   - Generator frequency (Hz).
%           .dc                     - Generator DC offset (V).
%           .harm_num               - Harmonic numbers for ADC filter setup
%                                     and data gathering.
%           .time_profile           - "ultra_fast" | "common" | "fine" |
%                                     "most_accurate".
%           .harm_profile           - Harmonic profile (see
%                                     TDFRA_fit_core.get_time_config).
%           .use_power_line_filter  - Logical, enable power-line filter.
%       Fig             - (Optional, default []) Figure or 1x2 axes array
%                         for real-time plotting during acquisition.
%       Zest            - (Optional, default []) Impedance estimate, struct
%                         with fields .type ("res"|"cap") and .value; used
%                         to forecast the initial range. If empty, the
%                         measurement starts from range 1.
%       Fixed_range     - (Optional, default []) Range number (1-6) to force
%                         a fixed range: disables autoranging, forces
%                         underrange mode on channel 2 and sets the
%                         overrange tolerance to 100%.
%       Self_cal_mode   - (Optional, default false) Debug self-calibration
%                         mode: selects the internal calibration standard
%                         (CAP_200p), switches current input to GND and
%                         generator to External.
%       Dev_handles     - (Optional, default []) Struct with fields .aster
%                         and .gen holding pre-initialized device objects
%                         ("no init" mode): connection and disconnection
%                         are then skipped.
%
%   OUTPUTS
%       Exit_flag       - Outcome code (see Time_domain_FRA README):
%                           0   - successful measurement.
%                           30  - timeout.
%                           40  - user stop (external break).
%                           101 / 201 - underrange / overrange on channel 1
%                                 (accepted, measurement stops).
%                           102 / 202 - underrange / overrange on channel 2;
%                                 handled internally by autoranging.
%       Ch_data_1       - TDFRA_fit_core.Ch_data_type object with channel 1
%                         (voltage) data. Empty object if Exit_flag == 40.
%       Ch_data_2       - Same for channel 2 (current-converted voltage).
%       R_Scale         - V-to-A scale coefficient (1/R_FB) of the last
%                         used range, as reported by the instrument.
%       Accuracy_conf   - Accuracy configuration from the final time
%                         profile (Profile.accuracy_conf).
%       Used_ranges     - Unique list of ranges tried during autoranging.
%       Last_used_range - Range of the final acquisition; [] if stopped.
%       Misc_data       - TDFRA_fit_core.Misc_data object returned by the last
%                         TDFRA_fit_core.data_gathering_loop call. It contains
%                         acquisition start/end timestamps and temperature
%                         samples for that acquisition attempt.
%
%   NOTES
%       * Unless Dev_handles is given, the function connects to the Aster
%         (and generator) and always disconnects before returning,
%         including on error (try/catch with rethrow).
%       * Possible ranges are limited by frequency
%         (Aster_FRA.get_possible_ranges); an error is raised if no range
%         is available for the requested frequency.
%       * Autoranging loop: exit 102 switches one range up, 202 forces one
%         range down, 101/201 accept the result and stop; revisiting an
%         already used range also stops the loop.
%       * The time profile is downgraded on ranges 5 and 6
%         (Aster_FRA.max_time_profile) and the time configuration is
%         recomputed after each range switch.
%       * After each range switch the function waits for the ADC filter to
%         settle (Aster_FRA.interruptible_wait, Filter_wait from
%         Aster_FRA.ADC_init); the wait is interruptible via stop button.
%       * If Exit_flag == 40, the channel data outputs are cleared to
%         empty objects and R_Scale is set to NaN.
%
%   See also Aster_FRA.single_freq_measurment, Aster_FRA.connect_to_devices,
%            Aster_FRA.ADC_init, Aster_FRA.set_range,
%            Aster_FRA.range_forecaster, Aster_FRA.max_time_profile,
%            TDFRA_fit_core.data_gathering_loop,
%            TDFRA_fit_core.get_time_config, TDFRA_fit_core.Misc_data.

function [Exit_flag, Ch_data_1, Ch_data_2, R_Scale, Accuracy_conf, ...
    Used_ranges, Last_used_range, Misc_data] = measure(Resources, Aster_addr, ...
    Settings, Fig, Zest, Fixed_range, Self_cal_mode, Dev_handles)
arguments
    Resources
    Aster_addr
    Settings
    Fig = []
    Zest = []
    Fixed_range = []
    Self_cal_mode = false
    Dev_handles = []
end

if isempty(Dev_handles)
    No_init_mode = false;
    [Aster, Gen] = Aster_FRA.connect_to_devices(Aster_addr);
else
    klog.disp("No init mode is active", "debug_full", "orange");
    No_init_mode = true;
    Aster = Dev_handles.aster;
    Gen = Dev_handles.gen;
end

GUI_range_ind = Resources.range_ind;

Gen_Voltage_level = Settings.amp;
Gen_freq = Settings.freq;
Gen_Offset_level = Settings.dc;
Harm_num = Settings.harm_num;
Time_profile = Settings.time_profile;
Harm_profile = Settings.harm_profile;
Use_power_line_filter = Settings.use_power_line_filter;

Full_main_time_counter = tic; % NOTE: debug
Freq = Gen_freq;
Period = 1/Freq;
Underrange_force_1 = true; % NOTE: for low input voltage level
Underrange_force_2 = false;
Overrange_tolerance = 0.2; % [%] // FIXME: (3) debug value
MAX_CH1_LIMIT = 10;
MAX_CH2_LIMIT = 5; % FIXME: (2) maybe 6? Where it is selected?

% FIXME: (2) fixed ranges list
if ~isempty(Fixed_range) && any(Fixed_range == [1 2 3 4 5 6])
    Underrange_force_2 = true;
    Overrange_tolerance = 100; % [%]
    Auto_range = false;
    Possible_ranges = Fixed_range;
else
    Auto_range = true;
    Possible_ranges = Aster_FRA.get_possible_ranges(Freq);
    if isempty(Possible_ranges)
        error(['No Range is avilable for f = ' num2str(Freq), ' Hz'])
    end
end

[Times_conf, Time_printer, ~, Profile] = TDFRA_fit_core.get_time_config(Period, ...
    Time_profile, Harm_profile);
% Time_printer(); % FIXME: (2) unused here and on line above

%--------------------------------
% FIXME: maybe this value should be placed inside gathering loop
Time_to_underrange = 0.1*Period; % [s] / FIXME: (3) why?

% FIXME: debug
if Time_to_underrange < 0.3
    Time_to_underrange = 0.3; % FIXME: (3) magic constant
end

Time_to_overrange = Time_to_underrange;
%--------------------------------

Last_used_range = [];

ERR = [];
try
    Aster_FRA.Gen_initiate(Gen, Gen_Voltage_level, Gen_freq, Gen_Offset_level);

    [Fs_new, Filter_wait] = Aster_FRA.ADC_init(Aster, Gen_freq, Harm_num, Times_conf);

    Channel_settings_1.underrange_force = Underrange_force_1;
    Channel_settings_1.max_ch1_limit = MAX_CH1_LIMIT;
    Channel_settings_1.time_to_underrange = Time_to_underrange;
    Channel_settings_1.time_to_overrange = Time_to_overrange;
    Channel_settings_1.overrange_tolerance = Overrange_tolerance;
    Channel_settings_1.fs = Fs_new;

    Channel_settings_2.underrange_force = Underrange_force_2;
    Channel_settings_2.max_ch1_limit = MAX_CH2_LIMIT;
    Channel_settings_2.time_to_underrange = Time_to_underrange;
    Channel_settings_2.time_to_overrange = Time_to_overrange;
    Channel_settings_2.overrange_tolerance = Overrange_tolerance;
    Channel_settings_2.fs = Fs_new;

    if Auto_range
        [Range_num_forecast, ~] = Aster_FRA.range_forecaster(Aster, Zest, ...
            Gen_Voltage_level, Gen_freq); % FIXME: (1) use DC bias here too

        if ~isempty(Range_num_forecast)
            Range_init_num = Range_num_forecast;
        else
            Range_init_num = 1;
        end

        if ~any(Range_init_num == Possible_ranges)
            % FIXME: (2) why this IF possible?
            Range_init_num = max(Possible_ranges);
            Channel_settings_2.underrange_force = true;
        end

        if Range_init_num == max(Possible_ranges)
            Channel_settings_2.underrange_force = true;
        end
    else
        Range_init_num = Fixed_range;
    end

    % FIXME: (0) changing Aster connection
    if ~No_init_mode
        Aster.set_connection_mode("I2V");
        Aster.initiate(); % FIXME: (1) updates current direction to internal I2V
        Aster.ADC_1_direction("internal"); % "internal", "external"
        Aster.ADC_2_direction("internal"); % "internal", "external"
    end
    
    % FIXME: (1) Self_cal_mode is now in debug state (need refactor)
    if Self_cal_mode
        Aster.Self_calibration_select("CAP_200p"); % "none", "CAP_200p", "RES_10M", "BOTH"
        Aster.Current_direction("GND"); % "GND", "I2V", "LCR", "Redirection"
        Aster.Gen_direction("External"); % "Internal", "Lock_in", "LCR", "External"
    else
        Aster.Self_calibration_select("none");
        Aster.Current_direction("I2V");
        Aster.Gen_direction("Internal");
    end

    [~, R_Scale, Aster_Range] = Aster_FRA.set_range(Aster, Range_init_num);
    if ~isempty(GUI_range_ind) && isvalid(GUI_range_ind)
        GUI_range_ind.set_range(Aster_Range, Possible_ranges);
    end
    % NOTE: update time and accuracy profiles
    [Time_profile_new, is_changed] = ...
        Aster_FRA.max_time_profile(Time_profile, Aster_Range);
    if is_changed
        [~, Time_printer, ~, Profile] = TDFRA_fit_core.get_time_config(Period, ...
            Time_profile_new, Harm_profile);
    end
    Time_printer(); % FIXME: (2) disp
    
    Aster_FRA.interruptible_wait(Filter_wait, 'Apply filter', Resources);
    Used_ranges = Aster_Range;
    Last_used_range = Aster_Range;

    Try_num = 0;
    stop = false;
    while ~stop % NOTE: main ranging loop
        if ~isempty(Resources)
            Stop_button = Resources.stop_button;
            stop_btn_flag = TDFRA_fit_gui.stop_check(Stop_button);
            if stop_btn_flag
                Exit_flag = 40; % NOTE: external break
                break;
            end
        end
        Try_num = Try_num + 1;
        klog.disp(['Try num = ' num2str(Try_num)], "debug_light")

        Aster.CMD_data_stream(1);

        Settings_g.use_power_line_filter = Use_power_line_filter;
        Settings_g.channel_settings_1 = Channel_settings_1;
        Settings_g.channel_settings_2 = Channel_settings_2;

        [Exit_flag, Ch_data_1, Ch_data_2, Misc_data] = ...
            TDFRA_fit_core.data_gathering_loop(Resources, ...
            Aster, Freq, Harm_num, Profile, Settings_g, Fig);

        Aster.CMD_data_stream(0);

        klog.disp(['Exit flag: ' num2str(Exit_flag) newline])

        if Exit_flag == 40
            break;
        end


        if Auto_range
            need_to_switch_range = false;
            switch_range_force = false;
            if Exit_flag == 0
                stop = true;
            elseif Exit_flag == 30
                stop = true;
            elseif Exit_flag == 102
                Aster_Range = Aster_Range + 1;
                if ~any(Aster_Range == Possible_ranges) % NOTE: ==max+1
                    Channel_settings_2.underrange_force = true;
                else
                    need_to_switch_range = true;
                end
            elseif Exit_flag == 202
                Aster_Range = Aster_Range - 1;
                need_to_switch_range = true;
                switch_range_force = true;
                Channel_settings_2.underrange_force = true;
                klog.disp('Underrange force on CH2 is active', 'debug_light');
            elseif Exit_flag == 101 || Exit_flag == 201
                stop = true;
            else
                klog.disp(['Unknown exit flag: ' num2str(Exit_flag)], "debug_light", "orange")
                stop = true;
            end

            if need_to_switch_range
                if any(Aster_Range == Used_ranges) && ~switch_range_force
                    stop = true;
                else
                    [flag, R_Scale, Aster_Range] = Aster_FRA.set_range(Aster, Aster_Range);
                    if ~isempty(GUI_range_ind) && isvalid(GUI_range_ind)
                        GUI_range_ind.set_range(Aster_Range, Possible_ranges);
                    end
                    if Aster_Range == max(Possible_ranges)
                        Channel_settings_2.underrange_force = true;
                    end
                    % NOTE: update time and accuracy profiles
                    [Time_profile_new, is_changed] = ...
                        Aster_FRA.max_time_profile(Time_profile, Aster_Range);
                    if is_changed
                        [~, time_printer, ~, Profile] = ...
                            TDFRA_fit_core.get_time_config(Period, ...
                            Time_profile_new, Harm_profile);
                        time_printer(); % FIXME: (2) disp
                    end

                    Aster_FRA.interruptible_wait(Filter_wait, 'Apply filter', Resources);
                    if ~flag
                        stop = true;
                    else
                        Used_ranges = unique([Used_ranges Aster_Range]);
                        Last_used_range = Aster_Range;
                    end
                end
            end
        else
            stop = true;
        end
    end
catch ERR
    if ~No_init_mode
        Aster_FRA.disconnect_devices(Aster, Gen);
        klog.disp('ERR finish | devices closed', 'common')
    end
    rethrow(ERR)
end

if ~No_init_mode
    Aster_FRA.disconnect_devices(Aster, Gen);
end
Accuracy_conf = Profile.accuracy_conf;

Full_main_time = toc(Full_main_time_counter);
klog.disp([newline ...
    '-----------------------------------------' newline ...
    '             Main fit finish' newline ...
    '-----------------------------------------' newline ...
    'Time: ' num2str(Full_main_time) ' s' newline ...
    '-----------------------------------------' newline], 'debug_light');

if Exit_flag == 40
    Ch_data_1 = TDFRA_fit_core.Ch_data_type.empty();
    Ch_data_2 = TDFRA_fit_core.Ch_data_type.empty();
    R_Scale = NaN;
    Used_ranges = [];
    Last_used_range = [];
end

end





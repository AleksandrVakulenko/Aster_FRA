%ADC_INIT  Configure sampling rate and ADC filter of the Aster device.
%
%   [Fs_new, Filter_wait] = ADC_init(Aster, Gen_freq, Harm_num, Times_conf)
%
%   Computes the sampling frequency and the ADC filter cutoff for the
%   given measurement frequency and time profile, sends both to the
%   instrument and returns the actual sampling rate together with the
%   filter settling time to wait before data gathering.
%
%   INPUTS
%       Aster       - Initialized Aster device object (Aster_dev).
%       Gen_freq    - Generator (fundamental) frequency, [Hz].
%       Harm_num    - Harmonic numbers to be measured ([] means
%                     fundamental only). The highest harmonic sets the
%                     filter cutoff.
%       Times_conf  - Time configuration struct from
%                     TDFRA_fit_core.get_time_config; only the field
%                     .time_profile is used here ("ultra_fast" |
%                     "common" | "fine" | "most_accurate").
%
%   OUTPUTS
%       Fs_new      - Actual sampling frequency accepted by the device,
%                     [Hz] (Aster.ADC_send_freq may adjust the requested
%                     value).
%       Filter_wait - Settling time of the ADC filter to wait before
%                     gathering, [s]: Number_of_periods / ADC_filter_Fc.
%
%   NOTES
%       * Per-profile settings (periods / min filter freq / Fs multiplier):
%           ultra_fast:    2 periods, 1.00 Hz, Fs = 5000*Gen_freq
%           common:        4 periods, 0.75 Hz, Fs = 2500*Gen_freq
%           fine:          4 periods, 0.50 Hz, Fs = 2000*Gen_freq
%           most_accurate: 5 periods, 0.20 Hz, Fs = 2000*Gen_freq
%       * Requested Fs is clamped to [500, 10000] Hz: 10 kSPS is the
%         hardware limit of the microcontroller; the lower bound keeps
%         enough samples per period for the filter and avoids gaps in
%         the data stream (at low Gen_freq this yields millions of
%         points per period — accepted by design).
%       * ADC_filter_Fc = max(Harm_num, 2)*Gen_freq, but not below the
%         per-profile Min_filter_freq. The device filter is a 2nd-order
%         digital IIR filter, common for both channels.
%
%   See also Aster_FRA.measure, Aster_FRA.interruptible_wait,
%            TDFRA_fit_core.get_time_config.

function [Fs_new, Filter_wait] = ADC_init(Aster, Gen_freq, ...
    Harm_num, Times_conf)

% NOTE: try to avoid zones without data transmission;
% + Aster limit is 10e3
LIMIT_FS_MIN = 500; % [Hz]
LIMIT_FS_MAX = 10e3; % [Hz]

switch Times_conf.time_profile
    case "ultra_fast"
        Number_of_periods = 2;
        Min_filter_freq = 1; % [Hz]
        Sampling_freq = 5000*Gen_freq;
    case  "common"
        Number_of_periods = 4;
        Min_filter_freq = 0.75; % [Hz]
        Sampling_freq = 2500*Gen_freq;
    case  "fine"
        Number_of_periods = 4;
        Min_filter_freq = 0.5; % [Hz]
        Sampling_freq = 2000*Gen_freq;
    case  "most_accurate"
        Number_of_periods = 5;
        Min_filter_freq = 0.20; % [Hz] % FIXME: (0) could be lower
        Sampling_freq = 2000*Gen_freq;
    otherwise
        error('unreachable code in ADC_init()')
end

% Min_filter_freq = 100; % FIXME: debug !!!!!

% Fs = 10e3; % FIXME: get from device!


if Sampling_freq < LIMIT_FS_MIN
    Sampling_freq = LIMIT_FS_MIN;
end

if Sampling_freq > LIMIT_FS_MAX
    Sampling_freq = LIMIT_FS_MAX;
end

if ~isempty(Harm_num)
    Max_harm = max(Harm_num);
else
    Max_harm = 1;
end

if Max_harm <= 2
    Max_harm = 2;
end

ADC_filter_Fc = Max_harm*Gen_freq;
if ADC_filter_Fc < Min_filter_freq
    ADC_filter_Fc = Min_filter_freq;
end
Filter_wait = Number_of_periods/ADC_filter_Fc;



Fs_new = Aster.ADC_send_freq(Sampling_freq);
Aster.ADC_filter(ADC_filter_Fc);

% FIXME: (0) check ADC2 range
% Aster.set_ADC_2_range(12);

% FIXME: 
klog.disp(['Fs = ' num2str(Fs_new) '; Fc = ' ...
    num2str(ADC_filter_Fc, '%0.3f') ' Hz'], "debug_light");

end

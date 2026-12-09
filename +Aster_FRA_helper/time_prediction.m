%TIME_PREDICTION  Rough estimate of the total sweep duration.
%
%   Time_prediction_m = time_prediction(Freq_arr, Time_profile)
%
%   Estimates the full measurement time of a frequency sweep from the
%   per-point period lengths and an empirical per-profile overhead
%   factor. For display purposes only.
%
%   INPUTS
%       Freq_arr     - Array of sweep frequencies, [Hz].
%       Time_profile - "ultra_fast" | "common" | "fine" |
%                      "most_accurate".
%
%   OUTPUTS
%       Time_prediction_m - Estimated total sweep time, [min].
%
%   NOTES
%       * Per-profile overhead multipliers applied to the signal period:
%         ultra_fast 1.16, common 1.47, fine 2.08, most_accurate 2.0
%         (empirical values; fine > most_accurate is a known
%         inconsistency).
%       * A minimum of 5 s per point is assumed regardless of frequency
%         (device setup, range switching, filter settling).
%       * The estimate does not account for autoranging retries and
%         range-5/6 settling waits, so it is a lower bound.
%
%   See also Aster_FRA.measure, Aster_FRA.ADC_init.

function Time_prediction_m = time_prediction(Freq_arr, Time_profile)

    Periods = 1./Freq_arr;
    if Time_profile == "common"
        Periods = Periods*1.47;
    elseif Time_profile == "fine"
        Periods = Periods*2.08;
    elseif Time_profile == "most_accurate"
        Periods = Periods*2.0;
    elseif Time_profile == "ultra_fast"
        Periods = Periods*1.16;
    end
    Periods(Periods < 5) = 5;
    Time_prediction_m = sum(Periods)/60;

end

%RANGE_FORECASTER  Predict the Aster range for the expected impedance.
%
%   [Range_num, Current_value] = range_forecaster(Ammeter, Zest, Amp, Freq)
%
%   Estimates the measurement current from the impedance estimate and
%   the generator amplitude, and selects the most sensitive range on
%   which the current-channel output voltage stays within its 5 V
%   limit. Used to choose the initial range before autoranging.
%
%   INPUTS
%       Ammeter - Current-measuring device object (Aster_dev) or the
%                 string "Aster_dev"; other device types yield no
%                 forecast.
%       Zest    - Impedance estimate, struct with fields:
%                   .type  - "res" | "cap";
%                   .value - resistance, [Ohm] or capacitance, [F].
%                 Empty Zest disables the forecast (the caller starts
%                 from range 1).
%       Amp     - Generator amplitude, [V].
%       Freq    - Measurement frequency, [Hz].
%
%   OUTPUTS
%       Range_num     - Predicted range number (1-6): the highest range
%                       with Current*|R_FB| <= 5 V over the nominal
%                       resistor list [200 10e3 1e6 100e6 10e9 1e12] Ohm;
%                       [] if no forecast is possible.
%       Current_value - Estimated current magnitude, [A].
%
%   NOTES
%       * For a capacitive estimate the impedance is computed as
%         1/(2*pi*i*f*C); only its magnitude is used. DC bias is not
%         taken into account (FIXME in code).
%       * An unknown Zest.type currently raises an error (undefined
%         variable) — a temporary guard, to be replaced by a meaningful
%         error (fix plan item 6).
%       * The forecast does not respect the frequency limits of the
%         ranges; the caller intersects the result with
%         Aster_FRA.get_possible_ranges.
%
%   See also Aster_FRA.measure, Aster_FRA.LCR_res_to_Zmodel,
%            Aster_FRA.get_possible_ranges, Aster_FRA.set_range.

function [Range_num, Current_value] = range_forecaster(Ammeter, Zest, Amp, Freq)

    if isempty(Zest)
        Range_num = [];
        Current_value = [];
        return;
    end
    
    if Zest.type == "cap"
        Res = 1/(2*pi*1i*Freq*Zest.value);
    elseif Zest.type == "res"
        Res = Zest.value;
    else
        error('unreachable')
    end
    
    Current = Amp/Res;
    
    Current_value = abs(Current);
    
    
    if class(Ammeter) == "Aster_dev" || Ammeter == "Aster_dev"
        Res_list = [200 10e3 1e6 100e6 10e9 1e12]; % Ohm
        V2_max = 5; % V
        V_out = Current_value * Res_list;
        List = V_out <= V2_max;
        ind = find(List);
        if ~isempty(ind)
            Range_num = ind(end);
        else
            Range_num = [];
        end
    else
        Range_num = [];
    end

end

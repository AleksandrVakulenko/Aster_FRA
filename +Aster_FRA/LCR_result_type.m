%LCR_RESULT_TYPE  Container for a single-point impedance result.
%
%   Common result format for both measurement sources: the Aster device
%   (filled by Aster_FRA.do_FRA_result) and an external LCR meter
%   (filled by Aster_FRA.LCR_measure). Used for sweep result arrays,
%   pre-measurement estimates and saving to files.
%
%   CONSTRUCTOR
%       obj = LCR_result_type(source)
%           source - Measurement source identifier, currently a string:
%                    "Aster_FRA" | "LCR" (to be replaced by an enum).
%
%   PROPERTIES
%       freq           - Measurement frequency, [Hz].
%       gen_amp        - Generator amplitude setting, [V].
%       gen_dc         - Generator DC offset setting, [V].
%       res_abs        - Impedance magnitude |Z|, [Ohm].
%       res_abs_err    - Full uncertainty of .res_abs, [Ohm].
%       phi            - Impedance phase, [deg].
%       phi_err        - Full uncertainty of .phi, [deg].
%       harm           - Array of Aster_FRA.LCR_harm_result_type
%                        (harmonics of the current channel); empty for
%                        LCR-meter results.
%       cap_par        - Parallel capacitance estimate, [F].
%       current        - Measured current (Aster only), [A].
%       current_error  - Uncertainty of .current, [A].
%       voltage        - Measured voltage amplitude (Aster only), [V].
%       voltage_error  - Uncertainty of .voltage, [V].
%       r_scale        - V-to-A scale coefficient used (Aster only).
%       range_n        - Aster range number of the measurement
%                        (Aster only; NaN for LCR).
%       source         - Measurement source string (set by constructor).
%       quality        - Data quality score, 0-100 (Aster only; see
%                        Aster_FRA.single_freq_measurment).
%
%   NOTES
%       * Fields that a source cannot provide are set to NaN.
%       * Validation of result arrays: Aster_FRA.FRA_results_check_valid,
%         Aster_FRA_helper.is_LCR_results_valid_as_pre.
%
%   See also Aster_FRA.LCR_harm_result_type, Aster_FRA.LCR_extra_data_type,
%            Aster_FRA.do_FRA_result, Aster_FRA.LCR_measure.


% FIXME: (3) add info header , add class constructor

classdef LCR_result_type

    methods (Access = public, Static)
        % FIXME: bad version control
%         function v = get_version()
%             v = [1 0 1];
%         end
    end

    methods (Access = public)
        function obj = LCR_result_type(source)
            obj.source = source;
        end
    end

    properties (Access = public)

        freq double = NaN; % Measurment frequency
        gen_amp double = NaN; % Measurment voltage level
        gen_dc double = NaN; % Measurment DC bias level

        res_abs double = NaN; % Resistance absolute value
        res_abs_err double = NaN; % Error of resistance absolute value

        phi double = NaN; % Resistance phase
        phi_err double = NaN; % Error of resistance phase

        harm Aster_FRA.LCR_harm_result_type;% Resistance harmonics struct

        cap_par double = NaN; % Cap value for result estimation

        current double = NaN;
        current_error double = NaN;
        voltage double = NaN;
        voltage_error double = NaN;

        r_scale double = NaN; % V to Amp scale coefficient
        range_n double = NaN; % The range number of FRA device used for this measurement

        source string = ""; % FIXME (2) make enum or class
        quality double = NaN; % NOTE: 0 - 100 scale quality
    end

end











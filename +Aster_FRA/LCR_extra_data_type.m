%LCR_EXTRA_DATA_TYPE  Container for auxiliary data of a measurement point.
%
%   Holds everything produced by Aster_FRA.single_freq_measurment beyond
%   the final impedance result (Aster_FRA.LCR_result_type): raw channel
%   data, per-channel fit results and residuals, quality scores and
%   ranging information. Allows recomputing the result offline with
%   different correction options (see Aster_FRA.do_FRA_result).
%
%   PROPERTIES
%       freq         - Measurement frequency, [Hz].
%       ch_data_1    - Acquired data of the voltage channel
%                      (TDFRA_fit_core.Ch_data_type).
%       ch_data_2    - Acquired data of the current channel
%                      (TDFRA_fit_core.Ch_data_type).
%       result_1     - Fit result of channel 1
%                      (TDFRA_fit_core.Result_type).
%       result_2     - Fit result of channel 2
%                      (TDFRA_fit_core.Result_type).
%       residuals_1  - Fit residuals of channel 1.
%       residuals_2  - Fit residuals of channel 2.
%       score        - Sub-struct with quality scores: .score_1,
%                      .score_2, .best_flag, .max_score (untyped, see
%                      TDFRA_fit_viewer.score_calc).
%       used_ranges  - All Aster ranges tried during autoranging.
%       aster_range  - Range of the final acquisition.
%       DEBUG        - Legacy debug data of both fits (to be removed).
%
%   NOTES
%       * Objects are filled field-by-field by the caller; the class has
%         no constructor (to be added).
%       * Used, in particular, for recalculating results from saved
%         Extra_data arrays (see Main scripts and
%         Aster_calibration.Cal_data_load_2).
%
%   See also Aster_FRA.LCR_result_type, Aster_FRA.LCR_harm_result_type,
%            Aster_FRA.single_freq_measurment, Aster_FRA.do_FRA_result.


% FIXME: (3) add info header / add class constructor

classdef LCR_extra_data_type

    methods (Access = public, Static)
        % FIXME: bad version control
%         function v = get_version()
%             v = [1 0 0];
%         end
    end

    properties (Access = public)

        freq double = NaN; % Measurment frequency
        ch_data_1 TDFRA_fit_core.Ch_data_type; % V ch
        ch_data_2 TDFRA_fit_core.Ch_data_type; % I ch

        result_1 TDFRA_fit_core.Result_type;
        result_2 TDFRA_fit_core.Result_type;

        residuals_1 double = NaN
        residuals_2 double = NaN

        score % FIXME: add type

        used_ranges double = NaN % all used ranges
        aster_range double = NaN % range for this results

        % FIXME: (3) delete this
        DEBUG % legacy debug data

    end

end











%LCR_HARM_RESULT_TYPE  Container for the impedance at one harmonic.
%
%   Holds the impedance (magnitude and phase with uncertainties) of a
%   single harmonic of the current channel (CH2), computed and corrected
%   by Harm_calc_and_corr inside Aster_FRA.do_FRA_result. Harmonic
%   objects are collected into the .harm array of
%   Aster_FRA.LCR_result_type.
%
%   PROPERTIES
%       n        - Harmonic number relative to the fundamental
%                  measurement frequency (the fundamental frequency
%                  itself is not stored — to be added).
%       res      - Impedance magnitude at the harmonic frequency, [Ohm].
%       res_err  - Full uncertainty of .res, [Ohm] (fit + calibration +
%                  instrument errors).
%       phi      - Phase at the harmonic frequency, [deg].
%       phi_err  - Full uncertainty of .phi, [deg].
%
%   NOTES
%       * Objects are filled field-by-field by the caller; the class has
%         no constructor (to be added).
%       * For LCR-meter results (source "LCR") the harmonic array is
%         empty — the instrument provides no harmonic data.
%
%   See also Aster_FRA.LCR_result_type, Aster_FRA.do_FRA_result.


% FIXME: (3) add info header , add class constructor

classdef LCR_harm_result_type

    methods (Access = public, Static)
        % FIXME: bad version control
%         function v = get_version()
%             v = [1 0 0];
%         end
    end

    properties (Access = public)

        % FIXME: (3) Maybe add basic freq
        n double = NaN;
        res double = NaN;
        res_err double = NaN;
        phi double = NaN;
        phi_err double = NaN;

    end

end











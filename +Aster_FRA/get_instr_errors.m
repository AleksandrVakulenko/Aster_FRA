%GET_INSTR_ERRORS  Instrument uncertainty of the Aster device per range.
%
%   [Amp_err_rel, Phi_err_abs] = get_instr_errors(range_num)
%
%   Returns the intrinsic amplitude and phase uncertainty of the
%   instrument for the given measurement range. Used by
%   Aster_FRA.do_FRA_result as part of the full error budget.
%
%   INPUTS
%       range_num   - Aster range number (1-6).
%
%   OUTPUTS
%       Amp_err_rel - Relative amplitude uncertainty (fraction, not %):
%           basic error of the range plus a temperature drift term
%           Temp_drift_error*1e-6*Temp_diff with a fixed assumed
%           temperature deviation Temp_diff = 12 K (room temperature
%           range 18-30 °C).
%       Phi_err_abs - Absolute phase uncertainty, [deg]:
%           basic value 0.08 deg times a per-range multiplier (1 1 1 2 3 5).
%
%   NOTES
%       * Per-range basic errors: amplitude 0.1 / 0.05 / 0.1 / 0.25 /
%         0.25 / 0.25 %; temperature drift 5 / 5 / 10 / 25 / 250 / 500 ppm.
%       * All values were selected experimentally (owner's data); they
%         are not from a datasheet.
%       * An invalid range number raises an error.
%
%   See also Aster_FRA.do_FRA_result, Aster_FRA.apply_calibration.

function [Amp_err_rel, Phi_err_abs] = get_instr_errors(range_num)

% NOTE: room T could be any value from 18 [C] to 30 [C]
Temp_diff = 12; % K

% NOTE: 0.05 is too low
% NOTE: maybe need 0.10
Phi_err_abs_basic = 0.08; % [deg] % FIXME: (3) magic constant

[Basic_amp_error, Temp_drift_error, Phi_err_mult] = ...
    get_instr_err_internal_new(range_num);

Amp_err_rel = Basic_amp_error/100 + Temp_drift_error*1e-6*Temp_diff;
Phi_err_abs = Phi_err_abs_basic*Phi_err_mult; 

end



%GET_INSTR_ERR_INTERNAL_NEW  Raw per-range instrument error table.
%   Returns the tabulated values for the given range (1-6):
%     Basic_amp_error   - basic amplitude error, [%]:
%                         0.1 / 0.05 / 0.1 / 0.25 / 0.25 / 0.25;
%     Temp_drift_error  - temperature drift, [ppm]:
%                         5 / 5 / 10 / 25 / 250 / 500;
%     Phi_err_mult      - phase error multiplier:
%                         1 / 1 / 1 / 2 / 3 / 5.
%   All values were selected experimentally. An invalid range number
%   raises an error. Conversion to final units (relative amplitude
%   error and absolute phase error in deg) is done by the caller,
%   get_instr_errors.
function [Basic_amp_error, Temp_drift_error, Phi_err_mult] = ...
    get_instr_err_internal_new(range_num)
% NOTE: version for new calibration type

switch range_num

    case 1
        Basic_amp_error = 0.1; % [%]
        Temp_drift_error = 5; % [ppm]
		Phi_err_mult = 1;
		
    case 2
        Basic_amp_error = 0.05; % [%]
        Temp_drift_error = 5; % [ppm]
		Phi_err_mult = 1;

    case 3
        Basic_amp_error = 0.1; % [%]
        Temp_drift_error = 10; % [ppm]
		Phi_err_mult = 1;

    case 4
        Basic_amp_error = 0.25; % [%]
        Temp_drift_error = 25; % [ppm]
		Phi_err_mult = 2;

    case 5
        Basic_amp_error = 0.25; % [%]
        Temp_drift_error = 250; % [ppm]
		Phi_err_mult = 3;

    case 6
        Basic_amp_error = 0.25; % [%]
        Temp_drift_error = 500; % [ppm]
		Phi_err_mult = 5;

    otherwise
        error('Wrong range number')

end

end

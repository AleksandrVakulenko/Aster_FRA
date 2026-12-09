%IS_LCR_RESULTS_VALID_AS_PRE  Can LCR results replace pre-measurements?
%
%   flag = is_LCR_results_valid_as_pre(LCR_res_arr)
%
%   Checks whether the already measured LCR points are good enough to
%   serve as the initial impedance estimate for range forecasting,
%   making the Aster pre-measurement (Aster_FRA.pre_measurment)
%   unnecessary.
%
%   INPUTS
%       LCR_res_arr - Array of Aster_FRA.LCR_result_type with LCR
%                     measurement results.
%
%   OUTPUTS
%       flag        - True if at least 2 valid points are found; the
%                     caller then uses the LCR array instead of running
%                     pre_measurment.
%
%   NOTES
%       * A point counts as valid if all of: freq < 200 Hz; res_abs,
%         res_abs_err, phi, phi_err are not NaN; relative magnitude
%         error < 10%; phase error < 10 deg.
%       * Complements Aster_FRA.FRA_results_check_valid (which checks
%         only presence/NaN, without quality limits) — unification is
%         an open question (FIXME in code).
%
%   See also Aster_FRA.pre_measurment, Aster_FRA.LCR_res_to_Zmodel,
%            Aster_FRA.FRA_results_check_valid, Aster_FRA.LCR_measure.

function flag = is_LCR_results_valid_as_pre(LCR_res_arr)
arguments
    LCR_res_arr Aster_FRA.LCR_result_type
end
    Freq_arr = [LCR_res_arr.freq];
    Res = [LCR_res_arr.res_abs];
    Res_err = [LCR_res_arr.res_abs_err];
    Phi = [LCR_res_arr.phi];
    Phi_err = [LCR_res_arr.phi_err];
    
    Res_rel_err = Res_err./Res;
    
    Freq_limit = 200;
    Res_rel_err_limit = 10; % [%]
    Phi_abs_err_limit = 10; % [deg]
    
    range = (Freq_arr < Freq_limit) & ~isnan(Res) & ~isnan(Res_err) & ...
        ~isnan(Phi) & ~isnan(Phi_err) & ...
        (Res_rel_err < Res_rel_err_limit/100) & ...
        (Phi_err < Phi_abs_err_limit);
    
    N = numel(find(range));
    
    flag = (N >= 2);
end

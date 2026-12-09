% FIX PLAN for Aster_FRA (as of 2026-11-22, after code review of commit 28acb23)
%
% HIGH PRIORITY
%
% 1) Cache Calibration_set.
%    Aster_calibration.open_storage() re-reads all 6 .mat files from disk
%    on every apply_calibration call, which itself runs per frequency
%    point and per harmonic. Pass calibration_set via options or use a
%    persistent cache.
%
% 2) Graceful stop-button exit without error().
%    Exit_flag == 40 in single_freq_measurment currently raises
%    error('The program has been terminated by the user.') and kills the
%    whole sweep. Temporary solution — replace with a clean abort.
%
% 3) Write README.md; clean up DOCS/.
%    DOCS/ holds outdated docstring copies of Time_domain_FRA functions
%    and old signatures — update or delete.
%
% MEDIUM PRIORITY
%
% 4) gen_init (Low_voltage_mode): scale DC_bias together with the
%    amplitude (x100/x1000). Hardware divides DC by the same divider, so
%    the software must scale it the same way.
%
% 5) Single source of hardware constants: range frequency limits
%    (get_possible_ranges + range_freq_limit), feedback resistor list
%    (Aster_r_scale / set_range / range_forecaster), channel limits
%    10/5 V (measure + do_FRA_result). Add otherwise-branch to
%    range_freq_limit. Long-term: query/change channel limits from the
%    instrument.
%
% 6) range_forecaster: unknown Zest.type is currently "temporarily fixed
%    by an error" (undefined Res -> crash) — raise a meaningful error
%    instead; fix comparing Ammeter == "Aster_dev" for objects of other
%    classes.
%
% 7) Section A00 in do_FRA_result: document the empirical error
%    corrections (Err_eq_amp / Err_eq_phi, thresholds, x2.0 / x1.3
%    factors), bind them to the instrument instance, add validation.
%
% 8) Calibration_function (apply_calibration): apply the Freq > F_LIMIT
%    check element-wise (currently an array condition acts as all(),
%    silently extrapolating); handle empty Amp/Phi outputs (crash / empty
%    results for harmonics); reshape(Amp,1,...) breaks column inputs.
%
% 9) Aster device simulator (in the spirit of test_gen.FRA_dummy_dev)
%    and new tests replacing the outdated TEST/ scripts
%    (TEST_display_results uses the non-existent field harm2;
%    TEST_Aster_LF_gen_mode loads local files).
%
% LOW PRIORITY
%
% 10) do_FRA_result: pass the instrument-measured R_Scale (set_range ->
%     get_current_range / set_sensitivity) instead of the nominal
%     Aster_r_scale value; the R_Scale output of measure is currently
%     dead code. Partly covered by the final standard-based calibration.
%
% 11) Main2.m is outdated and does not run (LCR_type cell instead of
%     LCR_device_name_type; missing Resources.range_ind; save references
%     Voltage_amp_arr) — update or delete; do NOT fix its caller code
%     (owner's decision).
%
% 12) LCR_measure: per-call connect/disconnect is a conscious decision
%     ("no guarantee the function is called again"); if a long-lived
%     multi-frequency sweep appears — consider keeping the connection.
%
% 13) set_range: unify the R_sense computation (I_range_top/5 vs
%     1/FB_res) — "we'll figure it out later" (owner).
%
% 14) Nan_harm_clear (local function at the end of do_FRA_result.m):
%     field .outphi -> .phi; inverted Delete_range condition (removes
%     valid harmonics). Call site is commented out — fix before enabling
%     or delete.
%
% 15) pre_measurment: magic constants Gen_freq = [1 70], Zest = 50 kOhm;
%     Noisy_env argument is ignored — LOWEST priority.
%
% 16) Cal_data_proc / Cal_data_load_2: convert scripts to functions
%     (workspace coupling via RN, Freq, Res, Phi), parametrize True_value
%     (currently hardcoded 195.9e-12), c_err is assigned before span is
%     converted to % for amp, the span > 1.0 threshold mixes % and deg.
%
% DROPPED (by design / ignored) — do not raise again without new data
%
% - get_instr_errors case 4: NOT a bug (review error — file transfer
%   artifact; Phi_err_mult = 2 is in place).
% - set_range: negative pause is allowed (owner).
% - single_freq_measurment: swallowing measurement errors and continuing
%   the sweep is a conscious decision.
% - interruptible_wait: early return on stop button is sufficient — the
%   program stops later by the button state.
% - ADC_init LIMIT_FS_MIN = 500 Hz: Fs cannot go below ~100-200 Hz
%   because of the filter; millions of points per period are tolerated.
% - Three Main scripts — debug/test only, not in use; Problem_01.txt,
%   TODO_LIST.m, index.m — ignored.
% - time_prediction: coefficients — ignored.
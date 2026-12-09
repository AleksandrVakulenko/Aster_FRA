%LCR_RES_TO_ZMODEL  Impedance model |Z|(f) from previous measurement results.
%
%   Zmodel = LCR_res_to_Zmodel(Result_arr_Aster, Results_arr_PRE)
%
%   Builds a simple frequency model of the impedance magnitude from the
%   results already obtained in the sweep and/or pre-measurement data.
%   The model is used to estimate the expected impedance at the next
%   frequency point (Z_est for range forecasting).
%
%   INPUTS
%       Result_arr_Aster - (Optional, default empty) Array of
%                          Aster_FRA.LCR_result_type with results of the
%                          current sweep; invalid entries are filtered
%                          out (Aster_FRA.FRA_results_check_valid).
%       Results_arr_PRE  - (Optional, default empty) Array of
%                          Aster_FRA.LCR_result_type with pre-measurement
%                          results (Aster_FRA.pre_measurment or suitable
%                          LCR points).
%
%   OUTPUTS
%       Zmodel  - Function handle Zmodel(f) returning the estimated
%                 impedance magnitude, [Ohm]: a poly1 fit over
%                 log10(f)-log10(|Z|) data points.
%
%   NOTES
%       * Fallbacks for missing data: no points at all — flat 1 MOhm
%         model (arbitrary start value); a single point — flat model at
%         its value; two or more points — straight line in log-log
%         (suitable for capacitive/resistive DUTs).
%       * The model is only a rough estimate for range forecasting, not
%         a measurement result; extrapolation over wide frequency spans
%         (e.g. from LCR data at >= 20 Hz down to 0.1 Hz) may be
%         inaccurate.
%
%   See also Aster_FRA.range_forecaster, Aster_FRA.pre_measurment,
%            Aster_FRA.FRA_results_check_valid,
%            Aster_FRA_helper.is_LCR_results_valid_as_pre.


function Zmodel = LCR_res_to_Zmodel(Result_arr_Aster, Results_arr_PRE)
arguments
    Result_arr_Aster Aster_FRA.LCR_result_type = Aster_FRA.LCR_result_type.empty
    Results_arr_PRE Aster_FRA.LCR_result_type = Aster_FRA.LCR_result_type.empty
end

    [Freq, Res] = unite_datasets(Result_arr_Aster, Results_arr_PRE);
    Zmodel = do_res_fit(Freq, Res);
    
end


%UNITE_DATASETS  Merge sweep and pre-measurement results into point arrays.
%   Combines valid |Z| points from the current sweep (invalid entries
%   removed via Aster_FRA.FRA_results_check_valid) and the
%   pre-measurement array, depending on how many points each has:
%     0 + 0   - fallback [1 100] Hz at 1 MOhm (arbitrary start value);
%     0 + 1   - flat model at the single PRE value;
%     0 + >=2 - PRE points as is;
%     1 + 0   - flat model at the single sweep value;
%     1 + >0  - sweep point followed by PRE points;
%     >=2     - sweep points only (PRE data no longer needed).
%   Returns parallel arrays Freq_out, [Hz] and Res_out, [Ohm].
function [Freq_out, Res_out] = unite_datasets(Result_arr_Aster, Results_arr_PRE)
arguments
    Result_arr_Aster Aster_FRA.LCR_result_type = Aster_FRA.LCR_result_type.empty
    Results_arr_PRE Aster_FRA.LCR_result_type = Aster_FRA.LCR_result_type.empty
end

    if ~isempty(Result_arr_Aster)
        inds = Aster_FRA.FRA_results_check_valid(Result_arr_Aster);
        Result_arr_Aster(~inds) = [];
    end
    
    N_result = numel(Result_arr_Aster);
    N_pre = numel(Results_arr_PRE);
    
    % Res_pre = [Results_arr_PRE.res_abs];
    % Freq_pre = [Results_arr_PRE.freq];
    
    % Res = [Result_arr_Aster.res_abs];
    % Freq = [Result_arr_Aster.freq];
    
    if N_result == 0 && N_pre == 0
        Freq_out = [1 100];
        Res_out = [1e6 1e6]; % NOTE: some random start value if noting is avilable
    
    elseif N_result == 0 && N_pre == 1
        Res_pre = [Results_arr_PRE.res_abs];
        Freq_out = [1 100];
        Res_out = [Res_pre(1) Res_pre(1)];
    
    elseif N_result == 0 && N_pre >= 2
        Res_pre = [Results_arr_PRE.res_abs];
        Freq_pre = [Results_arr_PRE.freq];
        Freq_out = Freq_pre;
        Res_out = Res_pre;
    
    elseif N_result == 1 && N_pre == 0
        Res = [Result_arr_Aster.res_abs];
        Freq_out = [1 100];
        Res_out = [Res(1) Res(1)];
    
    elseif N_result == 1 && N_pre > 0
        Res_pre = [Results_arr_PRE.res_abs];
        Freq_pre = [Results_arr_PRE.freq];
        Res = [Result_arr_Aster.res_abs];
        Freq = [Result_arr_Aster.freq];
        Freq_out = [Freq(1) Freq_pre];
        Res_out = [Res(1) Res_pre];
    
    elseif N_result >= 2
        Res = [Result_arr_Aster.res_abs];
        Freq = [Result_arr_Aster.freq];
        Freq_out = Freq;
        Res_out = Res;
    else
        N_result
        N_pre
        error('unreachable code')
    end
end


%DO_RES_FIT  Fit |Z|(f) by a straight line in log-log scale.
%   Fits poly1 over log10(Freq) vs log10(Res) (Curve Fitting Toolbox)
%   and returns a function handle Zmodel(f) = 10.^feval(fit, log10(f)),
%   [Ohm]. With exactly two points this is the line through them —
%   suitable for capacitive/resistive DUTs.
function Zmodel = do_res_fit(Freq, Res)
    Freq_log = log10(Freq);
    Res_log = log10(Res);
    
    % plot(Freq_log, Res_log, '.')
    
    if numel(Freq_log) ~= numel(Res_log)
        % NOTE: old debug sectioin
        %   delete this if never used
        disp('--------------')
        Freq_log
        Res_log
        disp('--------------')
        error('Data sizes do not match.')
    end

    [xData, yData] = prepareCurveData( Freq_log, Res_log );
    ft = fittype( 'poly1' );
    fitresult = fit( xData, yData, ft );
    
    Zmodel = @(f) 10.^feval(fitresult, log10(f));
end


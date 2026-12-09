%SET_RANGE  Switch the Aster current-input range and report its scale.
%
%   [flag, R_sense, Range] = set_range(Aster, Range)
%
%   Sets the requested current-input range (feedback resistor) of the
%   Aster device, waits for the range to settle and returns the V-to-A
%   scale of the active range as reported by the instrument.
%
%   INPUTS
%       Aster - Initialized Aster device object (Aster_dev).
%       Range - Requested range number (1-6).
%
%   OUTPUTS
%       flag    - True if the range number is valid (1-6); false
%                 otherwise (R_sense and Range are then empty).
%       R_sense - V-to-A scale coefficient (1/R_FB) of the active range:
%                 if no switch was needed — 1/FB_res from
%                 Aster.get_current_range; after a switch — derived from
%                 Aster.set_sensitivity as I_range_top/5 (5 V is the
%                 voltage limit of the current channel; the two
%                 computations are to be unified, fix plan item 13).
%       Range   - The range actually set (echo of the input).
%
%   NOTES
%       * Settling wait after switching: 1 s for range 5, 5 s for
%         range 6, 0.2 s otherwise; the time already elapsed since the
%         last switch (R_time from Aster.get_current_range) is
%         subtracted — a negative remaining pause is allowed (owner's
%         decision).
%       * The wait times were selected experimentally with a margin
%         (transient processes of the feedback circuit).
%       * Called on every range switch in Aster_FRA.measure.
%
%   See also Aster_FRA.measure, Aster_FRA.range_forecaster,
%            Aster_FRA.get_possible_ranges, Aster_FRA.max_time_profile.


function [flag, R_sense, Range] = set_range(Aster, Range)

    if Range < 1 || Range > 6
        flag = false;
        R_sense = [];
        Range = [];
    else
        flag = true;
    
        [R_num, R_time, FB_res] = Aster.get_current_range;
        R_sense = 1/FB_res; % FIMXE: calc here and below
    
        if R_num ~= Range
            Res_list = [200 10e3 1e6 100e6 10e9 1e12];
            Current_list = 2.5./Res_list;
            Current_pred = Current_list(Range);
    
            I_range_top = Aster.set_sensitivity(Current_pred);
            R_sense = 5/I_range_top;
            R_sense = 1/R_sense; % FIMXE: calc here and above
    
            R_time = 0;
    
            klog.disp([newline 'Aster range switched to: ' ...
                num2str(Range) newline], ...
                "debug_light")
        end
    
        if Range == 5
            klog.disp('Wait 1 sec ...')
            pause(1-R_time)
            klog.disp('Ready')
        elseif Range == 6
            klog.disp('Wait 5 sec ...')
            pause(5-R_time)
            klog.disp('Ready')
        else
            pause(0.2);
        end
    
    end

end







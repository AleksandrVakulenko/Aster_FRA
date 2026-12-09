%INTERRUPTIBLE_WAIT  Pause with progress display and stop-button polling.
%
%   interruptible_wait(time_s, msg, Resources)
%
%   Waits the given time (e.g. for the ADC filter to settle), printing
%   progress via klog and polling the GUI stop button. Pressing the
%   button ends the wait early — the calling program stops afterwards by
%   the button state (by design, no exit flag is returned).
%
%   INPUTS
%       time_s    - Wait duration, [s] (numeric, >= 0).
%       msg       - Message string shown in the progress output
%                   (appended in parentheses, e.g. "Apply filter").
%       Resources - Struct with the field .stop_button (GUI stop button
%                   handle), or [] to disable button polling.
%
%   NOTES
%       * Short waits (< 0.3 s): single pause(time_s) with one log line.
%       * Long waits: loop with intermediate pauses and progress output;
%         in "eco" count mode the interval is split into 10 steps
%         (display format '%0.1f'), otherwise the remaining time is
%         printed continuously ('%0.2f'). Current settings are the debug
%         defaults: disp_mode = "normal", Count_mode = "eco".
%       * Stop-button state is read via TDFRA_fit_gui.stop_check; the
%         function simply returns on a press.
%       * Planned to be moved into a Fern module (FIXME in code).
%
%   See also Aster_FRA.measure, Aster_FRA.ADC_init,
%            TDFRA_fit_gui.stop_check.


% FIXME: (2) move it to some Fern module

function interruptible_wait(time_s, msg, Resources)
arguments
    time_s (1,1) {mustBeNumeric(time_s), mustBeGreaterThanOrEqual(time_s, 0)}
    msg (1,1) string
    Resources
end

% FIXME: (2) currently it is a debug version settings
disp_mode = "normal";
Count_mode = "eco";

if ~isempty(Resources)
    stop_button = Resources.stop_button;
else
    stop_button = [];
end

msg = char(msg);
if msg ~= ""
    msg = [' (' msg ')'];
end

if time_s < 0.3
    if disp_mode == "normal"
        klog.disp(['Pause for ' num2str(round(time_s*100)/100) ' s' msg], ...
            "debug_light");
    end
    pause(time_s)
else
    if Count_mode == "eco"
        Num_of_disp = 10;
        FMT = '%0.1f';
    else
        Num_of_disp = inf;
        FMT = '%0.2f';
    end
  
    Pause_time = time_s/Num_of_disp;

    Timer = tic;
    stop = false;
    while ~stop
        Time = toc(Timer);

        % FIXME: place TDFRA_fit_gui.stop_check function inside stop_button
        stop_btn_flag = TDFRA_fit_gui.stop_check(stop_button);
        if stop_btn_flag
            return;
        end

        if Time > time_s
            stop = true;
        end
       
        if disp_mode == "normal"
            Time_disp = round(Time*100)/100;
            klog.disp([num2str(Time_disp, FMT) ' / ' num2str(time_s, FMT) msg], "debug_light")
        end

        Last = time_s - Time;
        if Pause_time > Last
            Pause_time = Last*0.95;
        end

        pause(Pause_time);
    end
end

end
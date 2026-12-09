%PRINT_ERROR_MSG  Print a formatted error message with the call stack.
%
%   print_error_msg(ERR, func_name)
%
%   Prints the message of a caught exception (via klog, highlighted in
%   orange) followed by its full call stack (file, function, line).
%   Used in catch-blocks where an error must be reported without
%   stopping the program — e.g. a failed measurement point inside a
%   frequency sweep (the sweep continues by design).
%
%   INPUTS
%       ERR       - MException object caught in a try/catch block.
%       func_name - (Optional, default []) Name of the function where
%                   the error occurred; added to the header line when
%                   given.
%
%   NOTES
%       * Planned to be upgraded and moved into a Fern module (FIXME in
%         code).
%       * The file also contains a commented-out usage example at the
%         end.
%
%   See also Aster_FRA.single_freq_measurment,
%            Aster_FRA_helper.check_LCR_avilable.


% NOTE: now it is a part of +Aster_FRA

% FIXME: upgrade and put in some Fern module

function print_error_msg(ERR, func_name)
arguments
    ERR
    func_name string = []
end
    Stack = ERR.stack;
    if ~isempty(func_name)
        klog.disp(['Error in ' char(func_name) ' function:' newline ...
            '>' newline ERR.message newline '<'], "common", 'orange');
    else
        klog.disp(['Error: ' newline ...
            '>' newline ERR.message newline '<'], "common", 'orange');
    end
    for i = 1:numel(Stack)
        disp(' ')
        klog.disp(['File: ' char(Stack(i).file) newline ...
            'Func: ' Stack(i).name newline ...
            'Line: ' num2str(Stack(i).line)], "common", "orange");
    end
    disp(' ')
end


%% TEST

% clc
% 
% nyan
% disp('safsdfad')
% 
% 
% 
% function nyan()
% try
%     nyan2()
% catch ERR
%     Aster_FRA_helper.print_error_msg(ERR, "nyan")
% end
% 
% 
% end
% 
% 
% 
% function nyan2()
% 
%     A = [1 2 3];
%     A(-2);
% end

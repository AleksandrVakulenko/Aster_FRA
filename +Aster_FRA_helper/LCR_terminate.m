%LCR_TERMINATE  Terminate the LCR meter and release the connection.
%
%   LCR_terminate(LCR_type)
%
%   Connects to the LCR meter, calls its terminate() method and deletes
%   the device object. Used after a series of LCR measurements in a
%   combined sweep to leave the instrument in an idle state.
%
%   INPUTS
%       LCR_type - Aster_FRA_helper.LCR_device_name_type object (device
%                  class name + address), or [] — then the function does
%                  nothing.
%
%   NOTES
%       * If the connection cannot be established, the function returns
%         silently (nothing to terminate).
%       * An error inside terminate() deletes the device object and is
%         rethrown.
%
%   See also Aster_FRA_helper.LCR_device_name_type,
%            Aster_FRA_helper.check_LCR_avilable, Aster_FRA.LCR_measure.

function LCR_terminate(LCR_type)
arguments
    LCR_type Aster_FRA_helper.LCR_device_name_type
end

    if isempty(LCR_type)
        return
    end
    
    try
        LCR_dev = LCR_type.init_connection();
    catch
        return
    end
    
    err = [];
    try
        LCR_dev.terminate;
    catch err
        delete(LCR_dev);
        rethrow(err);
    end
    
    if isempty(err)
        delete(LCR_dev);
    end
end
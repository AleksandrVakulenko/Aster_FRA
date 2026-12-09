%CHECK_LCR_AVILABLE  Test whether the LCR meter is reachable.
%
%   LCR_avilable = check_LCR_avilable(LCR_type)
%
%   Tries to establish a connection to the LCR meter and immediately
%   releases it. Used before a combined sweep to decide whether the
%   high-frequency part can be measured with the LCR meter.
%
%   INPUTS
%       LCR_type     - Aster_FRA_helper.LCR_device_name_type object, or
%                      LCR_device_name_type.empty (no LCR configured).
%
%   OUTPUTS
%       LCR_avilable - True if the connection was successfully opened
%                      and closed; false if LCR_type is empty or the
%                      connection failed (the error is then printed via
%                      Aster_FRA_helper.print_error_msg).
%
%   NOTES
%       * Only connectivity is checked — no measurement is performed.
%
%   See also Aster_FRA_helper.LCR_device_name_type,
%            Aster_FRA_helper.LCR_terminate, Aster_FRA.LCR_measure.

function LCR_avilable = check_LCR_avilable(LCR_type)
arguments
    LCR_type Aster_FRA_helper.LCR_device_name_type
end

    if isempty(LCR_type)
        LCR_avilable = false;
    else
        try
            LCR_dev = LCR_type.init_connection();
            delete(LCR_dev)
            LCR_avilable = true;
        catch ERR
            Aster_FRA_helper.print_error_msg(ERR);
            LCR_avilable = false;
        end
    end

end

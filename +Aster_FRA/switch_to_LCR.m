%SWITCH_TO_LCR  Switch the Aster connection relays to the external LCR meter.
%
%   switch_to_LCR(Aster_addr)
%
%   Connects to the Aster device, switches its connection mode to "LCR"
%   (the device under test is routed to the external LCR meter instead
%   of the internal I2V converter) and disconnects. Called before a
%   series of LCR measurements in a combined sweep.
%
%   INPUTS
%       Aster_addr - Address of the Aster instrument (COM port number on
%                    Windows, device path on Linux).
%
%   NOTES
%       * On error the device object is deleted and the error is
%         rethrown.
%       * The device stays in LCR mode until the next Aster measurement
%         reconnects and calls set_connection_mode("I2V") — this is done
%         automatically inside Aster_FRA.measure.
%
%   See also Aster_FRA.LCR_measure, Aster_FRA.measure,
%            Aster_FRA_helper.check_LCR_avilable.

function switch_to_LCR(Aster_addr)

    Aster = Aster_dev(Aster_addr);
    
    err = [];
    try
        Aster.set_connection_mode("LCR");
    catch err
        delete(Aster);
        rethrow(err)
    end
    
    if isempty(err)
        delete(Aster);
    end

end
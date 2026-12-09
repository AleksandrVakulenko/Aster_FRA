%CONNECT_TO_DEVICES  Connect to the Aster device and, optionally, a generator.
%
%   [Aster, Gen] = connect_to_devices(Aster_addr, Gen_type, Gen_addr)
%
%   Creates and initializes the Aster device object and the signal
%   generator object. The Aster's internal generator is used by default;
%   an external generator can be selected instead.
%
%   INPUTS
%       Aster_addr - Address of the Aster instrument (COM port number on
%                    Windows, device path such as "/dev/ttyACM0" on
%                    Linux).
%       Gen_type   - (Optional, default "Aster_dev") Generator source:
%           "Aster_dev"  - internal generator of the Aster device
%                          (Gen is the same object as Aster);
%           "SR860_dev"  - external SRS SR860 lock-in amplifier;
%           "AFG1022_dev"- external Tektronix AFG1022 generator.
%       Gen_addr   - (Optional, default []) Address of the external
%                    generator; ignored for "Aster_dev".
%
%   OUTPUTS
%       Aster - Initialized Aster device object (Aster_dev).
%       Gen   - Generator object: the same Aster object for "Aster_dev",
%               or an initialized SR860_dev / AFG1022_dev object.
%
%   NOTES
%       * If the external generator connection fails, the already opened
%         Aster object is deleted before the error is rethrown.
%       * Pair every call with Aster_FRA.disconnect_devices to release
%         the devices (done automatically inside Aster_FRA.measure
%         unless "no init" mode is used).
%
%   See also Aster_FRA.disconnect_devices, Aster_FRA.Gen_initiate,
%            Aster_FRA.measure.

function [Aster, Gen] = connect_to_devices(Aster_addr, Gen_type, Gen_addr)
arguments
    Aster_addr
    Gen_type {mustBeMember(Gen_type, ...
        ["Aster_dev", "SR860_dev", "AFG1022_dev"])} = "Aster_dev"
    Gen_addr = [];
end

Aster = Aster_dev(Aster_addr);

switch Gen_type
    case "Aster_dev"
        Gen = Aster;
    case "SR860_dev"
        try
            Gen = SR860_dev(Gen_addr);
        catch err
            delete(Aster);
            rethrow(err);
        end
    case "AFG1022_dev"
        try
            Gen = AFG1022_dev(Gen_addr);
        catch err
            delete(Aster);
            rethrow(err);
        end
    otherwise
        error('Wrong Generator device type')
end

end

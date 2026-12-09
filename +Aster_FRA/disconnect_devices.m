%DISCONNECT_DEVICES  Shut down and release the Aster device and generator.
%
%   disconnect_devices(Aster, Gen)
%
%   Terminates measurement activity on both devices and deletes their
%   objects. Complementary function to Aster_FRA.connect_to_devices.
%
%   INPUTS
%       Aster - Aster device object (Aster_dev).
%       Gen   - Generator object, as returned by
%               Aster_FRA.connect_to_devices: either the same Aster
%               object (internal generator) or an external generator
%               object (SR860_dev / AFG1022_dev).
%
%   NOTES
%       * If the internal generator is used (Gen is the Aster object),
%         only the generator output is switched off
%         (Aster_FRA.gen_terminate) and the shared object is terminated
%         and deleted once.
%       * For an external generator both objects are terminated and
%         deleted separately: Gen.terminate + delete, then
%         Aster.terminate + delete.
%       * Called automatically at the end of Aster_FRA.measure (also on
%         error) unless "no init" mode (Dev_handles) is used.
%
%   See also Aster_FRA.connect_to_devices, Aster_FRA.gen_terminate,
%            Aster_FRA.measure.

function disconnect_devices(Aster, Gen)
    if class(Gen) == "Aster_dev"
        Aster_FRA.gen_terminate(Aster);
    else
        Gen.terminate();
        delete(Gen);
    end
    Aster.terminate();
    delete(Aster);
end

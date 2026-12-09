%GEN_INITIATE  Configure and start the signal generator.
%
%   Gen_initiate(Gen, Gen_Voltage_level, Gen_freq, DC_bias)
%
%   Dispatches generator setup to the driver matching the generator
%   class: internal Aster generator or an external instrument. The
%   generator is left running (output active) after the call.
%
%   INPUTS
%       Gen              - Generator object: Aster_dev (internal
%                          generator), SR860_dev or AFG1022_dev, as
%                          created by Aster_FRA.connect_to_devices.
%       Gen_Voltage_level- Output amplitude, [V].
%       Gen_freq         - Output frequency, [Hz].
%       DC_bias          - (Optional, default 0) DC offset, [V].
%
%   NOTES
%       * Aster_dev: setup via Aster_FRA.gen_init, which selects the
%         high-voltage (AD817) or low-voltage (OPA182 with divider)
%         output path by the total level |amp| + |dc|.
%       * SR860_dev: set_gen_config(amp, freq, dc) + initiate.
%       * AFG1022_dev: sine function, set_amp/set_freq/set_offset +
%         initiate.
%       * Other classes raise an error.
%
%   See also Aster_FRA.gen_init, Aster_FRA.gen_terminate,
%            Aster_FRA.connect_to_devices, Aster_FRA.measure.


function Gen_initiate(Gen, Gen_Voltage_level, Gen_freq, DC_bias)
arguments
    Gen
    Gen_Voltage_level
    Gen_freq
    DC_bias = 0
end
    if class(Gen) == "SR860_dev"
        Gen.set_gen_config(Gen_Voltage_level, Gen_freq, DC_bias);
        Gen.initiate();
    elseif class(Gen) == "AFG1022_dev"
        Gen.set_func("sin");
        Gen.set_amp(Gen_Voltage_level, "amp");
        Gen.set_freq(Gen_freq);
        Gen.set_offset(DC_bias);
        Gen.initiate();
    elseif class(Gen) == "Aster_dev"
        Aster_FRA.gen_init(Gen, Gen_Voltage_level, Gen_freq, DC_bias);
        % FIXME: place delay into Aster class
%         pause(0.2); % FIXME: (0) debug pause
    else
        error('Wong gen class')
    end

end
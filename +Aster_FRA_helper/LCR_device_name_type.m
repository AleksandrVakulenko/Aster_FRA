%LCR_DEVICE_NAME_TYPE  LCR device descriptor: class name + address.
%
%   Lightweight value object that stores how to reach the LCR meter
%   (device class name and its address) and creates a connected device
%   object on demand. Passed around instead of raw strings so that the
%   connection parameters travel as one validated entity.
%
%   CONSTRUCTOR
%       obj = LCR_device_name_type(class_name, address_string)
%           class_name     - Name of the LCR device class implementing
%                            adev_traits.LCR_meter_traits (e.g.
%                            "LCR_E4980AL", "LCR_8230_dev").
%           address_string - (Optional, default []) Device address in
%                            the format expected by the device class
%                            (e.g. GPIB number; type validation to be
%                            added).
%
%   METHODS
%       dev_obj = init_connection(obj)
%           Creates and returns a connected device object:
%           feval(class_name, address_string). The caller owns the
%           object and must delete it (see Aster_FRA.LCR_measure,
%           Aster_FRA_helper.LCR_terminate,
%           Aster_FRA_helper.check_LCR_avilable).
%
%   NOTES
%       * Properties are private; the descriptor is immutable after
%         construction.
%       * An empty array of this type (LCR_device_name_type.empty)
%         conventionally means "no LCR meter available".
%
%   See also Aster_FRA.LCR_measure, Aster_FRA_helper.check_LCR_avilable,
%            Aster_FRA_helper.LCR_terminate.


classdef LCR_device_name_type

    properties (Access = private)
        class_name_ string
        address_string_ = []% FIXME: (1) add arguments types
    end

    methods (Access = public)
        function obj = LCR_device_name_type(class_name, address_string)
            arguments
                class_name string
                address_string = []% FIXME: (1) add arguments types
            end
                obj.class_name_ = class_name;
                obj.address_string_ = address_string;
        end

        function dev_obj = init_connection(obj)
            dev_obj = feval(obj.class_name_, obj.address_string_);
        end
    end


end
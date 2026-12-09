%GET_POSSIBLE_RANGES  Ranges of the Aster device usable at a given frequency.
%
%   Possible_ranges = get_possible_ranges(freq)
%
%   INPUTS
%       freq            - Measurement frequency, [Hz].
%
%   OUTPUTS
%       Possible_ranges - Subset of [1 2 3 4 5 6]: ranges whose upper
%                         frequency limit is not below freq. Empty if no
%                         range can be used at this frequency (freq above
%                         the 200 Hz instrument limit).
%
%   NOTES
%       * Upper frequency limits per range: [200 200 200 70 2 0.2] Hz
%         (ranges 1-6). The limits were selected experimentally by the
%         maximum acceptable phase-response deviation from 0 deg.
%       * The same limit table is duplicated in
%         Aster_FRA.range_freq_limit (used by the calibration code) —
%         unification is pending (fix plan item 5).
%
%   See also Aster_FRA.range_freq_limit, Aster_FRA.measure,
%            Aster_FRA.range_forecaster.

function Possible_ranges = get_possible_ranges(freq)

Freq_limit = [200 200 200 70 2 0.2]; % Hz

range = Freq_limit >= freq;

Possible_ranges = [1 2 3 4 5 6];
Possible_ranges(~range) = [];

end

"""Check a 5 V rail: set psu1 ch1 to 5 V with a 0.5 A limit and require 4.9–5.1 V.

    guppi put check_rail.py tests/check_rail.py
    guppi run check_rail
"""

import openhtf as htf
from openhtf.util import units

from guppi import plugs


@htf.plug(psu=plugs.PSU1)  # the device with id psu1
@htf.measures(htf.Measurement("vout").with_units(units.VOLT).in_range(4.9, 5.1))
def check_rail(test, psu):
    psu.set_current(1, 0.5)  # current limit first
    psu.set_voltage(1, 5.0)
    psu.set_output(1, True)
    test.measurements.vout = psu.measure_voltage(1)  # outputs go off when the run ends


test = htf.Test(check_rail)

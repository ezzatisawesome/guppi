"""Check the board's current draw: power it at 5 V from psu1 ch1 and require 0.1–0.8 A.

    guppi put check_current.py tests/check_current.py
    guppi run check_current
"""

import openhtf as htf
from openhtf.util import units

from guppi import plugs, sleep


@htf.plug(psu=plugs.PSU1)  # the device with id psu1
@htf.measures(htf.Measurement("current").with_units(units.AMPERE).in_range(0.1, 0.8))
def current_draw(test, psu):
    psu.set_current(1, 1.0)  # current limit first: above the 0.8 A top limit
    psu.set_voltage(1, 5.0)
    psu.set_output(1, True)
    sleep(1)  # let the board start up
    test.measurements.current = psu.measure_current(1)  # outputs go off when the run ends


test = htf.Test(current_draw)

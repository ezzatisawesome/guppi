"""Sweep input voltage and load current; fail if the output ever leaves 4.9–5.1 V.

psu1 feeds the board, load1 sinks its output.

    guppi put characterize.py tests/characterize.py
    guppi run characterize
"""

import openhtf as htf
from openhtf.util import units

from guppi import capture_artifact, plugs, progress, rig, sleep

VIN_V = [20, 28, 36]
IOUT_A = [0.5, 1.0]
SETTLE_S = 0.2


@htf.plug(psu=plugs.PSU1, load=plugs.LOAD1)
@htf.measures(htf.Measurement("vout_min").with_units(units.VOLT).in_range(4.9, 5.1))
def characterize(test, psu, load):
    psu.set_current(1, 2.0)  # limit first
    psu.set_voltage(1, VIN_V[0])  # so turning on doesn't apply the last setpoint
    load.set_mode(1, "CC")  # nothing switches mode for you
    psu.set_output(1, True)
    load.set_output(1, True)
    vout = []
    for vin in VIN_V:
        psu.set_voltage(1, vin)
        for iout in IOUT_A:
            load.set_current(1, iout)
            sleep(SETTLE_S)
            vout.append(rig.wait_for("load1.1.voltage"))  # the board's output, read after the settle
            progress(len(vout), len(VIN_V) * len(IOUT_A))
    capture_artifact("sweep.characterize.vout", {"v": vout, "sample_rate": 1.0, "unit": "V"},
                     phase="characterize")
    test.measurements.vout_min = min(vout)


test = htf.Test(characterize)

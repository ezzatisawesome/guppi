# Example: switch motor power and read motor temperatures

**This is an example.** You're testing a drone's motors. A relay switches their
power on and off, and a thermocouple on each motor reads how hot it gets. Both
connect to one DAQ, a box that reads sensors and switches lines. By the end
you'll have:

- a Motor power switch and the motor temperatures on a dashboard
- the same switch from Python
- a test that runs the motors for 30 seconds and fails if motor 1 goes over
  60 °C

Any DAQ or relay box works the same way. Swap in yours.

![The test setup: your laptop reaches the rig's box over the network; the rig's box connects to the DAQ, daq1, over USB; the DAQ's line DIO0 drives a relay that switches the motor supply's + wire to the motors, and a thermocouple on each motor goes back to the DAQ](images/setup-motors.svg)

## 1. Pick the hardware

| You want | One box that does it |
|---|---|
| Thermocouples and a few relays | Measurement Computing USB-TC: 8 thermocouples, 8 digital lines |
| Thermocouples only | Pico USB TC-08: 8 thermocouples |
| Relays only | Measurement Computing E-DIO24: 24 digital lines, over the network |

This example uses the USB-TC. Other models:
[Relays and digital I/O](instruments.md#relays-and-digital-io),
[Thermocouples](instruments.md#thermocouples-type-k).

## 2. Wire the relay

![The DAQ's DIO0 and GND go to the relay module's IN and GND; the relay's COM and NO switch the + wire from the motor supply to the motors](images/daq-wiring.svg)

The DAQ's digital line only tells the relay when to switch. The motor current
flows through the relay's contacts, never through the DAQ.

Before you wire it, check the relay module's datasheet:

- it must switch at the DAQ's output level, 3.3 or 5 V
- its input must draw less current than the DAQ's line can give
- many modules need their own supply on a `VCC` pin

Plug the thermocouples into inputs 0 to 3, one per motor.

## 3. Add the DAQ

1. On the rig's box (the computer your instruments plug into, which can be your laptop), install the DAQ's library once:
   `guppi rack deps install daq`, then `guppi rack restart`. (Not on Windows.
   For a Pico, `guppi rack deps install pico` prints the steps.)
2. Plug the DAQ in. On the **Devices** page, click **Scan**, then **Add** on it.
   If it isn't found, click **+**, type `USB-TC` and pick
   **Measurement Computing UsbTc**.
3. Give it the id `daq1` and fill in two rows:
   - Thermocouples (`thermocouples`): which inputs have one, and its type:
     `{0: K, 1: K, 2: K, 3: K}`
   - Dio outputs (`dio_outputs`): which lines drive relays: `[0]`
4. Click **Save**.

Thermocouple 0 is now the reading `daq1.temp0`, in °C, and digital line 0 is
the switch `daq1.dio0`.

## 4. Put it on a dashboard

![A Motors panel: a Motor power switch and four motor temperatures](images/daq-dashboard.png)

1. Open a dashboard, or make one with **New ▸ Dashboard**. Click **Edit**.
2. Find `dio0` in the **Channels** list and drag it onto the page. It becomes
   an on/off switch.
3. Drag `temp0` onto the page. It shows motor 1's temperature. Do the same for
   `temp1` to `temp3`.
4. Click each block and type a **Label**: `Motor power`, `Motor 1`, and so on.
5. Click **Done**.

Click Motor power to switch the motors on and off.

## 5. Switch it from Python

From your laptop or the rig's box ([Control the rig with Python](python.md)):

```python
import guppi
rig = guppi.connect("bench.local")

rig.set("daq1.dio0", True)    # motor power on
print(rig.read("daq1.temp0")) # motor 1, in °C
rig.set("daq1.dio0", False)   # motor power off
```

## 6. Use it in a test

```python
import openhtf as htf
from openhtf.util import units

from guppi import rig, sleep


@htf.measures(htf.Measurement("motor_temp").with_units(units.DEGREE_CELSIUS).in_range(maximum=60))
def spin_motors(test):
    rig.set("daq1.dio0", True)  # motor power on
    sleep(30)
    test.measurements.motor_temp = rig.wait_for("daq1.temp0")  # motor 1, in °C


test = htf.Test(spin_motors)
```

`rig.set` switches the line and checks it switched. `rig.wait_for` waits for
a new reading. When the run ends, pass or fail, Guppi turns the line off and the
motors stop. How to save and run it: [Write a test](openhtf-authoring-guide.md).

## Make it yours

| Change | Where |
|---|---|
| More relays | Add their lines to the Dio outputs row: `[0, 1, 2]` gives `daq1.dio0` to `daq1.dio2` |
| Another thermocouple type | Change `K` in the Thermocouples row |
| A Pico TC-08 | It counts inputs from 1, so its first one is `daq1.temp1` |
| No hardware yet | The simulated DAQ names its relays `daq1.relay1` to `daq1.relay8` |
| Settings later | Click the DAQ on the Devices page, then **Connection ▸ Advanced** |

`guppi catalog daq1` lists every name the DAQ has.

## More examples

- [Read a pressure sensor](example-pressure-sensor.md)
- [Your board over USB serial](example-board-serial.md)

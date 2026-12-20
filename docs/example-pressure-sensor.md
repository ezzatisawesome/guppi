# Example: read a pressure sensor

**This is an example.** A tank has a pressure sensor on it. The sensor reads 0
to 100 psi and puts out a voltage: 0.5 V when the tank is empty, 4.5 V at
100 psi. By the end you'll have:

- the tank pressure live in psi
- a dashboard readout that turns red above 80 psi
- a test that passes when the tank holds 40 to 60 psi

Any sensor with a voltage output works the same way. Only the numbers change.

![The test setup: your laptop reaches the rig's box over the network; the rig's box connects to the DAQ, daq1, over USB; the sensor on the tank sends its signal to the DAQ and is powered by a 5 V supply](images/setup-pressure.svg)

## 1. Wire it

The sensor plugs into a DAQ, a box that reads voltages. This example uses a
Measurement Computing USB-1608G ([other DAQs](instruments.md)).

![A 5 V supply powers the sensor; the sensor's signal goes to the DAQ's CH0H and its ground to AGND; the DAQ reads it as daq1.ai0](images/pressure-wiring.svg)

The sensor has three wires: power, ground and signal. Check its datasheet for
the supply voltage. Join the sensor's ground to the DAQ's `AGND`, or the
reading drifts.

## 2. Add the DAQ

1. On the rig's box (the computer your instruments plug into, which can be your laptop), install the DAQ's library once:
   `guppi rack deps install daq`, then `guppi rack restart`. (Not on Windows.)
2. Plug the DAQ into the rig's box. On the **Devices** page, click **Scan**,
   then **Add** on it. If it isn't found, click **+**, type `1608` and pick
   **Measurement Computing Usb1608G**.
3. Give it the id `daq1` and click **Save**.

Input 0 is now the reading `daq1.ai0`, in volts. With the tank empty it should
read about 0.5 V.

## 3. Turn volts into psi

![The line from 0.5 V = 0 psi to 4.5 V = 100 psi; 2.5 V is 50 psi; 80 psi, the alarm, is 3.7 V](images/pressure-scale.svg)

Every volt above 0.5 V is 25 psi. Guppi does this sum for you when you type it
in place of a reading:

```text
(daq1.ai0 - 0.5) * 25 [psi]
```

`[psi]` is the unit. To plot it, open a data view, type the line into the
**Channels** search and press Enter. More:
[Signals and formulas](dashboards.md#signals-and-formulas).

## 4. Put it on a dashboard

1. Open a dashboard, or make one with **New ▸ Dashboard**. Click **Edit**.
2. Find `ai0` in the **Channels** list and drag it onto the page.
3. Click the new block. In **Channel**, type `(daq1.ai0 - 0.5) * 25 [psi]` and
   press Enter. In **Label**, type `Tank pressure`.
4. Under **Limits**, set **Fail above** to `80`. Above 80 psi the block turns
   red.
5. Click **Done**.

## 5. Check it in a test

The test reads the volts and does the same sum:

```python
import openhtf as htf

from guppi import rig


@htf.measures(htf.Measurement("tank_psi").in_range(40, 60))
def check_pressure(test):
    volts = rig.wait_for("daq1.ai0")
    test.measurements.tank_psi = (volts - 0.5) * 25


test = htf.Test(check_pressure)
```

It passes when the tank holds 40 to 60 psi. How to save and run it:
[Write a test](openhtf-authoring-guide.md).

To stop every test the moment the tank goes over 80 psi, add a
[safety limit](rig-config.md#safety-abort-limits--safety) on `daq1.ai0` at
3.7 V.

## Make it yours

| Change | Where |
|---|---|
| Your sensor's range | `0.5` is its voltage at zero, `25` is psi per volt: (100 − 0) ÷ (4.5 − 0.5) |
| Another input | `CH1H` is `daq1.ai1`, and so on |
| A 4–20 mA sensor | Put a 250 Ω resistor from the input to `AGND`: 4 mA reads 1 V, 20 mA reads 5 V |

## More examples

- [Switch motor power and read motor temperatures](daq.md)
- [Your board over USB serial](example-board-serial.md)

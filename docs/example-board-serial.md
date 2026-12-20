# Example: your board over USB serial

**This is an example.** You're testing your own board. Over USB serial it
prints a line like `V=3.31 I=0.120` twice a second, and it restarts when it
receives `RESET`. By the end you'll have:

- the board's voltage and current live in Guppi
- a **Reset** button in the app
- a test that resets the board and checks its voltage

Anything you can talk to from Python works the same way: a sensor, a motor
controller, an instrument Guppi has no driver for.

![The board prints V=3.31 I=0.120 to myboard.py on the rig's box, which sends the readings to the Guppi app; pressing Reset in the app sends RESET back to the board](images/board-serial.svg)

A short Python program on the rig's box (the computer your instruments plug into, which can be your laptop) sits between the board and Guppi. It
reads the board's lines and passes the numbers on. When someone presses
**Reset**, it sends `RESET` to the board.

## 1. Install what the program needs

On the rig's box, install guppi-py and pyserial
([Install guppi-py](scripts.md#1-install-guppi-py) has the details for a Pi):

```
python -m pip install guppi-py pyserial
```

## 2. Write the program

Save this as `myboard.py`. Change `/dev/ttyACM0` to your board's port. On
Windows it's a name like `COM3`, shown in Device Manager.

```python
import serial

import guppi

board = serial.Serial("/dev/ttyACM0", 115200, timeout=1)


@guppi.command
def reset() -> str:            # a Reset button in the app
    board.write(b"RESET\n")
    return "reset sent"


while True:
    line = board.readline().decode(errors="ignore").strip()   # "V=3.31 I=0.120"
    try:
        fields = dict(part.split("=") for part in line.split())
        guppi.telemetry(voltage=float(fields["V"]), current=float(fields["I"]))
    except (ValueError, KeyError):
        continue                                   # skip anything else it prints
```

`guppi.telemetry` sends readings to Guppi. `@guppi.command` turns a function into
a button.

This assumes the board keeps its USB port while it resets. If the port
disappears and comes back (common for boards with USB built into the chip),
the program stops with a `SerialException`: run it as a
[service](scripts.md#keep-it-running-after-a-reboot) so it starts again.

## 3. Run it and look

```
python myboard.py
```

Leave it running. On the **Devices** page there's a new device, `myboard`,
named after the file, with live **voltage** and **current** and a **Reset**
button. Plot `myboard.voltage` in a data view like any instrument's reading.

## 4. Put Reset on a dashboard

1. Open a dashboard and click **Edit**.
2. In **Blocks**, under **Layout and text**, drag **Script button** onto the
   page.
3. Click it. In **Label**, type `Reset board`. In **Script**, replace the
   starter code with:

   ```js
   await rig.send("myboard.reset", {});
   ```

   ([Buttons and sequences](sequences.md) has more you can do in a script.)

4. Click **Done**.

## 5. Use it in a test

```python
import openhtf as htf
from openhtf.util import units

from guppi import rig, sleep


@htf.measures(htf.Measurement("board_v").with_units(units.VOLT).in_range(3.2, 3.4))
def check_board(test):
    rig.send("myboard.reset")   # press Reset and wait for the reply
    sleep(2)                    # give the board time to boot
    test.measurements.board_v = rig.wait_for("myboard.voltage")


test = htf.Test(check_board)
```

It passes when the board reads 3.2 to 3.4 V after a reset. `rig.send` runs the same
command as the Reset button. To record which board each run tested, see
[Check every board](check-every-board.md).

## Make it yours

| Change | Where |
|---|---|
| What your board prints | The `while` loop: read a line, pull the numbers out, `guppi.telemetry` them |
| More buttons | Another function with `@guppi.command`. Its arguments become inputs on the button |
| A setting you change from the app | [`guppi.settings`](scripts.md#3-add-a-setting-you-can-change-in-the-app) |
| Keep it running after a reboot | [Make it a service](scripts.md#keep-it-running-after-a-reboot) |

## More examples

- [Switch motor power and read motor temperatures](daq.md)
- [Read a pressure sensor](example-pressure-sensor.md)

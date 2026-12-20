# Bring anything into Guppi

Anything you can reach from Python can live in Guppi next to your instruments:
an instrument Guppi doesn't support yet, the board you're testing, a sensor
read through its maker's library, a motor controller, your own control loop.
Once it's in, its readings plot and join test runs, its settings change from
the app, and its functions become buttons that tests can press.

![A three-line program calls guppi.telemetry(temp=…); on the Devices page a new row, mysensor, shows temp 21.4 °C](images/script-device.svg)

There are two ways:

| | Your own Python program | A driver |
|---|---|---|
| You write | Your usual code, plus a few `guppi` lines | One Python class |
| Who talks to the hardware | Your program | Guppi |
| Best for | Something you already have code or a library for | An instrument you want found, connected and turned off safely by Guppi |
| Time | Minutes | An hour or more |

Below: your own program. For a driver, see [Write a driver](drivers.md).

## 1. Install guppi-py

On the rig's box (the computer your instruments plug into), usually (to run it elsewhere, see
[the variables below](#every-call-and-setting)). On Windows, or a Mac with
Python from python.org:

```
python -m pip install guppi-py
```

On a Pi, Debian or Ubuntu, or a Mac with Homebrew Python, that Python refuses
`pip install` (`externally-managed-environment`), so make a Python environment
for your programs once. On Debian or Ubuntu, `sudo apt install python3-venv`
first if the next line says venv is missing.

```
python3 -m venv ~/guppi-env
source ~/guppi-env/bin/activate
python -m pip install guppi-py
```

Run `source ~/guppi-env/bin/activate` again in each new terminal; after it,
`python` is that environment's. Install your program's other libraries (your
board's SDK, `pyserial`, …) into it the same way, with `python -m pip install`.
This isn't the Python Guppi installed for itself: leave that one alone.

With no internet, install the copy that comes with the rig:

| Rig | Wheel |
| --- | --- |
| Linux, Pi | `/opt/guppi/src/packages/guppi-py/dist/guppi_py-*.whl` |
| Mac | `~/Library/Guppi/src/packages/guppi-py/dist/guppi_py-*.whl` |
| Windows | `%LOCALAPPDATA%\Guppi\src\packages\guppi-py\dist\guppi_py-*.whl` |

Rigs installed before v0.32 don't have it; update the rig first. (`pip install
guppi` is someone else's package.)

## 2. Send a reading to Guppi

Save this as `mysensor.py` and run `python mysensor.py`:

```python
import random
import time

import guppi

while True:
    temp = 20 + random.random()        # stand-in for your sensor: put your read here
    guppi.telemetry(temp=temp)         # send it to Guppi as the reading "temp"
    time.sleep(0.5)
```

Open the app's **Devices** page: `mysensor` is there, with a live `temp`. It's
named after the file, and it's there while the program runs. Plot
`mysensor.temp` like any other reading.

This `guppi` is the guppi-py package. Tests say `from guppi import rig` too,
but that `guppi` is Guppi's own, on the rig.

## 3. Add a setting you can change in the app

```python
knobs = guppi.settings(setpoint=25.0)  # a setting, starting at 25.0

while True:
    temp = 20 + random.random()
    guppi.telemetry(temp=temp, too_hot=temp > knobs.setpoint)
    time.sleep(0.5)
```

`mysensor.setpoint` now shows on its Devices row. Change it there (or with
`guppi set mysensor.setpoint 20.5`) and `knobs.setpoint` changes in your running
program, within a second. A restart goes back to the value in the code.

## 4. Add a button to the app

```python
@guppi.command
def reset(level: float = 0.0) -> str:  # parameters become inputs on the button
    # ... your code ...
    return f"reset to {level}"         # shown to whoever pressed it
```

`reset` appears as a button on the device. A test or the CLI can press it too:
`guppi send mysensor.reset level=1`.

## 5. Use it in tests and dashboards

| From | How |
|---|---|
| A dashboard | Its paths: `mysensor.temp`, `mysensor.setpoint` |
| A test, button | `rig.send("mysensor.reset", level=1)` waits for the result. A test that starts before the program waits up to 10 s for it. |
| A test, setting | `rig.set("mysensor.setpoint", 22.0)` sets it and checks it took |
| An abort limit | Readings can trip [safety limits](rig-config.md#safety-abort-limits--safety) like an instrument's |

## Keep it running after a reboot

The device exists only while your program runs. To keep it running after you
log out or reboot a Pi or other Linux rig's box, make it a service. Guppi itself
doesn't start when the rig's box starts: after a reboot, run `guppi up`, and
your program shows up again. Replace `you` with your login, and `/home/you/mysensor.py` with the full path of your program:

```
sudo tee /etc/systemd/system/mysensor.service >/dev/null <<'EOF'
[Unit]
Description=mysensor, a Guppi device
After=network-online.target

[Service]
User=you
Environment=PYTHONUNBUFFERED=1
ExecStart=/home/you/guppi-env/bin/python /home/you/mysensor.py
Restart=always

[Install]
WantedBy=multi-user.target
EOF
sudo systemctl enable --now mysensor
```

`systemctl status mysensor` shows whether it runs; `journalctl -u mysensor`
shows its output. On Windows, start it from Task Scheduler at log on.
With no rig to talk to, settings keep their defaults and the newest 20,000
readings wait to be sent once it connects; nothing raises into your loop.

## Examples

- [Your board over USB serial](example-board-serial.md): readings and a Reset button
- A pressure controller, with readings, settings, a button and logging:
  `packages/guppi-py/examples/pressure_ctrl.py` in the Guppi source

## Every call and setting

| Call | Does |
|---|---|
| `guppi.telemetry(name=value, …)` | Readings, stamped on the rig's clock: numbers, on/offs or text. They plot, join runs and can trip abort limits. |
| `guppi.settings(name=default, …)` | Settings, changeable live; read every second like an instrument's. |
| `@guppi.command` | A button; parameters become inputs, the return value is shown. `@guppi.command(timeout_s=30)` sets how long callers wait. |

Buttons run on their own thread; settings apply in the order sent. `logging`
lines at WARNING and up, and tracebacks, go to the `<name>.log` channel.

| Variable | Where | Default | Sets |
|---|---|---|---|
| `GUPPI_NAME` | your program | file name | device name |
| `GUPPI_HOST` | your program | `127.0.0.1` | the rack's address |
| `GUPPI_PORT` | your program | `8081` | the rack's script port |
| `GUPPI_DISABLE` | your program | | `1` turns Guppi off |
| `GUPPI_SCRIPTS_HOST` | rack | `RACK_HOST`, else `127.0.0.1` | where the script port listens |
| `GUPPI_SCRIPTS_PORT` | rack | `8081` | script port; must differ from `RACK_PORT` |

To run your program on another computer, set `GUPPI_SCRIPTS_HOST=0.0.0.0` on
the rig's box and `GUPPI_HOST=<rig's address>` for your program. The port has no
password: only do this on a network you trust.

### Limits

Each is logged once while your program keeps running: a value whose type
differs from that name's first value is skipped; a setting or button named like
a driver method (`connect`, `measure`, `invoke`, `drain`, …) is skipped; text
over 64 KB is cut; an invalid `timeout_s` becomes 30 s; a button still running
past its timeout refuses new presses until it returns. A name already used by a
running copy or an instrument refuses the program: set another `GUPPI_NAME`.

## Next steps

- [Control the rig with Python](python.md): from your laptop or the rig's box
- [Write a driver](drivers.md): when Guppi should find, connect and switch it off for you

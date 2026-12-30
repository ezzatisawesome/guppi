# Control the rig with Python

A short Python script can read your instruments, change settings, run tests and
save results. Run it on your laptop and it reaches the rig over the network.
Copy the same file to the rig's box (the computer your instruments plug into)
and it runs there unchanged.

![The same bench.py runs on your laptop, reaching the rig over the network, or on the rig itself](images/same-script.svg)

Run it on your laptop to try things and pull data into a spreadsheet; on the
rig's box for overnight runs that must keep going when your laptop sleeps.

## 1. Install guppi-py

On your laptop (on the rig's box instead:
[how](scripts.md#1-install-guppi-py)):

1. Install Python 3 from [python.org](https://www.python.org/downloads/). On
   Windows, tick **Add python.exe to PATH** in the installer.
2. Open a terminal: **Terminal** on a Mac, **PowerShell** on Windows. On a Mac,
   type `python3` wherever this page says `python`.
3. Install Guppi's Python package:

   ```
   python -m pip install guppi-py
   ```

   `python -m pip` installs into the same Python that runs your scripts.

   No internet, or `pip` can't find it? [Install it from the rig](#install-without-internet).

Your laptop must be on the same network as the rig. A Windows or Mac rig
answers only itself until you re-run its installer with the network option
([Install](install.md)).

## 2. Your first script: read a voltage

Make a file called `bench.py` in any text editor (VS Code, Notepad, TextEdit in
plain-text mode) with these three lines. In Notepad, set **Save as type** to
**All files**, or it saves `bench.py.txt`.

```python
import guppi                        # Guppi's Python package
rig = guppi.connect("bench.local")  # connect to your rig
print(rig.read("psu1.1.voltage"))   # show psu1 output 1's voltage
```

`bench.local` is your rig's name: whatever `hostname` prints on the rig's box,
plus `.local`. Put yours in its place, or its IP address
(`guppi.connect("192.168.1.40")`). The scripts below use `bench.local` too: change
it in each.

On the rig's box itself, the same file works, and `guppi.connect()` with nothing
in the brackets finds the rig on it.

This `guppi` is the guppi-py package. Tests say `from guppi import plugs` too,
but that `guppi` is Guppi's own, on the rig.

Run it from the terminal. First go to the folder where you saved it, such as
your Desktop:

```
cd Desktop
python bench.py
```

You should see a number, such as `5.002` (or `0.0` while the output is off).
That came live from the instrument.

- `"psu1.1.voltage"` is a **path**: which instrument, which output, which
  reading.

  ![psu1.1.voltage: instrument psu1, output 1, reading voltage](images/signal-path.svg)

  The app's Devices page shows each
  instrument's id under its name. `print(rig.signals("psu1"))` lists
  all of psu1's paths.

## 3. Change a setting

```python
import guppi
rig = guppi.connect("bench.local")

rig.set("psu1.1.current", 0.5)   # current limit 0.5 A: set it first
rig.set("psu1.1.voltage", 5.0)   # output voltage 5 V
rig.set("psu1.1.output", True)   # turn the output on
print(rig.read("psu1.1.voltage"))
rig.set("psu1.1.output", False)  # and off again
```

`rig.read("psu1.1.voltage")` is what the supply measures. What it's set to is
`psu1.1.voltage_setpoint`; `rig.set` takes either name, changes the setting,
and returns the setting read back from the instrument, so you can check it
took (a scope, for example, rounds to 1-2-5).
[Every way to set a value](control.md#every-way-to-set-a-value).

> **Two people, one bench.** In the app, one person at a time can hold
> **control** of a rig (click the rig's name in the header, then **Take**), so
> clicks from two browsers never cross. Scripts don't take part: yours isn't
> blocked when someone holds control, and two scripts can set the same
> instrument. Agree who drives the bench.

> **Stopping.** An output your script turns on stays on until your script turns
> it off. Stopping your script, or a `timeout_s`, doesn't stop a test it started;
> `rig.abort()` does.

## 4. Repeat something: a loop

To try several voltages, put the steps in a `for` loop. Python runs the indented
lines once for each value in the list. Check 4.5 to 5.5 V is safe for whatever is
connected to `psu1` output 1 first. A real supply may name its settings
differently: `print(rig.signals("psu1"))` lists them.

```python
import time
import guppi
rig = guppi.connect("bench.local")

rig.set("psu1.1.current", 0.5)
rig.set("psu1.1.output", True)
for volts in [4.5, 5.0, 5.5]:  # volts takes each value in turn
    rig.set("psu1.1.voltage", volts)
    time.sleep(0.5)            # half a second to settle
    print(volts, rig.read("psu1.1.voltage"))
rig.set("psu1.1.output", False)
```

You'll see one line per step: the voltage you asked for, then the one measured.
Open a data view with `psu1.1.voltage` in the app while it runs to see each step live.

## 5. Run a test and check the result

A **test** is a Python file saved on the rig with pass/fail limits (see
[Write a test](openhtf-authoring-guide.md#the-loop)). Your script can start it
and wait for the verdict:

```python
import guppi
rig = guppi.connect("bench.local")

# run tests/check_rail.py for board SN-0042, and wait
result = rig.run("check_rail", serial="SN-0042")
print(result.status)         # pass, fail, error, aborted or partial
print(result.measurements)   # {'vout': 5.01}
if not result.passed:
    print("Failed:", result.error)
```

`rig.run` waits until the run ends. If the test asks a question, answer it in
the app. Its outputs turn off when the run ends, however it ends
([which ones](openhtf-authoring-guide.md#6-stay-safe)).

## 6. Save readings to a spreadsheet

The simplest way: write each reading to a CSV file as you take it. This is the
loop from step 4, saving every step:

```python
import csv
import time
import guppi
rig = guppi.connect("bench.local")

rig.set("psu1.1.current", 0.5)
rig.set("psu1.1.output", True)
with open("steps.csv", "w", newline="") as f:
    writer = csv.writer(f)
    writer.writerow(["set_v", "measured_v"])        # the header row
    for volts in [4.5, 5.0, 5.5]:
        rig.set("psu1.1.voltage", volts)
        time.sleep(0.5)
        writer.writerow([volts, rig.read("psu1.1.voltage")])
rig.set("psu1.1.output", False)
```

Open `steps.csv` in Excel: one row per step.

To get readings Guppi already stored, ask for its history instead:

```python
import csv
import guppi
rig = guppi.connect("bench.local")

# the last hour of stored readings
rows = rig.history("psu1.1.voltage", since="1h")
with open("voltage.csv", "w", newline="") as f:
    columns = ["t", "value", "v_min", "v_max"]
    writer = csv.DictWriter(f, fieldnames=columns, extrasaction="ignore")
    writer.writeheader()
    writer.writerows(rows)
```

Guppi stores readings only while the rig records (**Record** in the app) and
during test runs, so this returns readings from those times. Each row is a short
time slice: `value` is its average, `v_min` and `v_max` its lowest and highest
reading, so a spike still shows. `t` is seconds since 1970 (UTC). For every
single sample, pass `raw=True`. `since` takes `"15m"`, `"2h"`, `"3d"`, or a date
like `"2026-12-18T09:00"` in your computer's local time.

## Install without internet

If `pip` can't find `guppi-py`, copy it from the rig instead. It sits on the rig's box at:

| Rig | File |
|---|---|
| Linux, Pi | `/opt/guppi/src/packages/guppi-py/dist/guppi_py-*.whl` |
| Mac | `~/Library/Guppi/src/packages/guppi-py/dist/guppi_py-*.whl` |
| Windows | `%LOCALAPPDATA%\Guppi\src\packages\guppi-py\dist\guppi_py-*.whl` |

Copy it to your laptop (a USB stick works). From a Pi, in a terminal on your
laptop (PowerShell has `scp` built in):

```
scp you@bench.local:/opt/guppi/src/packages/guppi-py/dist/guppi_py-*.whl .
python -m pip install ./guppi_py-0.2.0-py3-none-any.whl
```

Use the exact file name you copied (`ls` or `dir` shows it).

## When something goes wrong

| You see | Means |
|---|---|
| `can't reach the hub at http://bench.local:8000` | Wrong name, the rig is off, or your laptop isn't on its network. Try the rig's IP address (`hostname -I` on the rig's box prints it). |
| `can't reach the hub at http://127.0.0.1:8000` on your laptop | The rig's name is missing: `guppi.connect("bench.local")`. |
| `several rigs … pass rig=` | Pick one: `guppi.connect("bench.local", rig="Condor")`. |
| `404` with a path | That path doesn't exist. List the real ones: `print(rig.signals("psu1"))`. |
| `didn't start: …` | The test file has an error, or isn't saved on the rig. Run `guppi test check` on it. |
| `504` on `read` | The instrument didn't answer in time. Check it's connected on the Devices page. |
| `command not found: python` (Mac) | Type `python3` instead. |
| `ModuleNotFoundError: No module named 'guppi'` | Step 1's `pip install` went to a different Python. Run `python -m pip install guppi-py`. |
| `error: externally-managed-environment` | This Python won't take packages system-wide (Linux, a Pi, Homebrew). Make an environment once: `python3 -m venv ~/guppi-env`, then `source ~/guppi-env/bin/activate`, and install again. |
| `module 'guppi' has no attribute 'connect'` | An older `guppi-py` (before 0.2). Run `python -m pip install -U guppi-py`, or update the rig and copy its wheel again. |

## How it works

![rig.set travels from your laptop to the rig and on to the supply; the reading comes back](images/command-roundtrip.svg)

Each call goes to the rig's hub over HTTP (port 8000 on a bench, HTTPS through
Guppi Cloud): `read` asks the instrument live, `set` waits for it to act. A test you `run` runs on the rig
itself, so closing your laptop doesn't stop it.

## Going further

- Guppi Cloud: run `guppi login` on the computer the script runs on, then
  `guppi.connect("cloud")`. Run `guppi control allow` on the rig's box once
  so the cloud may change settings. An API key in `GUPPI_TOKEN`
  (`guppi keys create --name my-script`) works for reading only.
- Every call, what it returns, its limits and errors: [Python API](python-api.md#from-a-script).
- Your own hardware or code inside Guppi: [Bring anything into Guppi](scripts.md).

# Get started

## How it works

Guppi does two things with everything on your bench: it shows and records
every reading, and it lets you change settings and switch outputs. That works
for your instruments, the board you're testing, and anything else you can reach
from Python.

Guppi runs on one computer at the bench, wired to your hardware: a Raspberry
Pi, a PC, or your laptop. Guppi calls it the **rig's box**. The rig's box and
everything wired to it is your **rig**. You use it from a web app or from
Python, on the rig's box or from your laptop.

![Your laptop (a web browser or a Python script) reaches the rig over the network; the rig is the rig's box running Guppi plus the instruments wired to it](images/how-it-works.svg)

## How you use it

You connect your hardware, watch its readings, control it, then automate the
checks as tests. Click in the web app, or write a few lines of
[Python](python.md): they do the same things to the same rig.

| | In the web app | In Python |
|---|---|---|
| **Connect** an instrument | **Devices** ▸ **Scan** ▸ **Add** | |
| **Watch** and record readings | [Data view](telemetry.md), with **Record** on | `rig.read("psu1.1.voltage")`, `rig.history(...)` |
| **Control** it | **Devices** panel, or a [dashboard](control.md) | `rig.set("psu1.1.voltage", 5.0)` |
| **Test** it, pass or fail | [Test](openhtf-authoring-guide.md): right-click it in **Folders** ▸ **Run** | `rig.run("check_rail")` |

An [AI agent or assistant](cli.md#connect-an-ai-app) can also do any of this for you.

The rest of this page sets up a rig on your own network, with no account, and
takes one instrument through all four. To share it with a team later, link it to
[Guppi Cloud](install.md#link-a-rig-to-guppi-cloud).

## Before you begin

You need a computer at the bench, on the same network as your instruments: a
Raspberry Pi 4 or 5 with the 64-bit Raspberry Pi OS (or any 64-bit Debian or
Ubuntu machine), a Windows 10 or 11 PC, or a Mac with Apple Silicon, such as
your laptop. This is the **rig's box**.

Type the commands on this page in a terminal **on the rig's box**. On a Pi with
no screen, open that terminal from your laptop: `ssh you@bench.local` (your
login on the Pi, and its name).

## 1. Install Guppi

On the rig's box. Linux or Raspberry Pi:

```
curl -fsSL https://github.com/ezzatisawesome/guppi/releases/latest/download/install.sh \
  | sudo bash
```

Windows, in PowerShell (not as administrator):

```
irm https://github.com/ezzatisawesome/guppi/releases/latest/download/install.ps1 | iex
```

Mac:

```
curl -fsSL https://github.com/ezzatisawesome/guppi/releases/latest/download/install-mac.sh \
  | bash
```

It takes a few minutes. Then open a new terminal window, or over SSH log out and `ssh` in again. An old window says `command not found`.

## 2. Start Guppi and open the app

```
guppi up
```

Leave it running, and open a second terminal on the rig's box for the
commands below (over SSH: a second `ssh` window). Guppi stops when you close
this window or restart the rig's box: run `guppi up` again
([run it in the background](install.md#run-guppi-in-the-background)).

- On the rig's box, open `http://localhost:8000`.
- From your laptop, when the rig is a Pi or Linux machine, open
  `http://<name>.local:8000`, where `<name>` is what `hostname` prints on the
  rig's box. If that doesn't open, use its IP address instead: `hostname -I`
  prints it
  (`http://192.168.1.40:8000`). A Windows or Mac rig opens only on itself until
  you re-run its installer with the network option ([Install](install.md)).

## 3. Connect your instrument

1. In the app, click the rig's name in the header and choose **Devices**.


2. Click **Scan**. Your instrument shows in the **Found** list.
3. Click **Add** on it.

![Scan finds your instrument; Add puts it on the Devices page with its id, psu1, and a live reading](images/add-instrument.svg)

Each instrument gets an id, like `psu1`, that tests and scripts use. The Devices
page shows it under each instrument's name (`Rigol DP832 · psu1`).
More ways, and what to do when one doesn't show up:
[Add an instrument](add-instruments.md). Not supported, or it's your own board?
[Bring anything into Guppi](scripts.md).

### No hardware? Add a simulated supply

Add this to `~/.guppi/rig_config.yml` (`~` is your home folder; Windows:
`%USERPROFILE%\.guppi\rig_config.yml`; on a Pi, `nano ~/.guppi/rig_config.yml`
opens it), then run `guppi rack restart` (it restarts the part of Guppi that
talks to instruments). Spaces matter in this file: paste it
as shown. If the file already has `rig:` and `devices:`, add only the lines
from `- id: psu1` down, lined up under the other `- id:` entries.

```yaml
rig:
  devices:
    - id: psu1
      name: Sim supply
      type: SimPSU
      num_channels: 2
      connection: { type: sim, address: "sim://psu1" }
```

## 4. Watch it

Click the Guppi logo (top left) to go to **Pages**, choose **New ▸ Data view**,
then click readings in the **Channels** panel: `psu1.1.voltage` and
`psu1.1.current` (how much current the board draws). They plot live. Press **Record** in the page header to keep
what you plot. A test run keeps its own readings either way.


![A data view plotting psu1.1.voltage and psu1.1.current: the stretch recorded while Record was on is kept; before and after it is not](images/record-capture.svg)

More: [Data views](telemetry.md).

## 5. Control it

On the **Devices** page, click `psu1`. Under **CH1**, click **Voltage setpoint**,
type `5` and click **Set**. The output button beside **CH1** shows its state:
it reads **Off**; click it to turn the output on, and it reads **On**.
**Voltage** reads about 5 V, and the plot from step 4 follows.

![psu1's panel on the Devices page: CH1 on, reading 4.993 V and 499.4 mA, with a 5 V voltage setpoint and a 500 mA current setpoint](images/devices-control.png)

To put switches and setpoints for several instruments on one page, build a
[dashboard](control.md#make-a-dashboard). Every way to change a setting:
[Every way to set a value](control.md#every-way-to-set-a-value).

## 6. Test it

A test is a Python file that sets your instruments, measures, and checks the
value against its limits. You don't have to write this yourself:
[have an AI agent write it](openhtf-authoring-guide.md#have-an-ai-agent-write-it).

In the file below, `@htf.plug(psu=plugs.PSU1)` hands the supply `psu1` to the
test as `psu`, and `in_range(4.9, 5.1)` is the pass range: the test passes if
the measured voltage is between 4.9 and 5.1 V. On the rig's box, save it as
`~/guppi-workspace/tests/check_rail.py` (Windows:
`%USERPROFILE%\guppi-workspace\tests\check_rail.py`). On a Pi without a desktop:
`nano ~/guppi-workspace/tests/check_rail.py`, paste, then Ctrl-O, Enter, Ctrl-X
to save and exit. Check that 5 V and 0.5 A
are safe for what's connected to `psu1` output 1.

```python
import openhtf as htf
from openhtf.util import units
from guppi import plugs

@htf.plug(psu=plugs.PSU1)   # the instrument with id psu1
@htf.measures(htf.Measurement("vout").with_units(units.VOLT).in_range(4.9, 5.1))
def check_rail(test, psu):
    psu.set_current(1, 0.5)    # output 1: current limit first
    psu.set_voltage(1, 5.0)
    psu.set_output(1, True)
    test.measurements.vout = psu.measure_voltage(1)

test = htf.Test(check_rail)
```

If your supply's id isn't `psu1`, write its id in capitals instead of `PSU1`
(`psu2` is `plugs.PSU2`).

Check it (this powers nothing), then run it:

```
guppi test check ~/guppi-workspace/tests/check_rail.py
guppi run check_rail
```

It prints PASS or FAIL and a link to the run. It passes when `vout` is inside
`in_range(4.9, 5.1)`:

![5.01 V is inside the pass range of 4.9 to 5.1 V, so it passes; 5.21 V is outside, so it fails](images/limit-check.svg)

## 7. Change it, run again, share it

Edit the limits in `in_range(4.9, 5.1)`, save, and run `guppi run check_rail`
again. Every run is kept under the test in the app's **Folders** panel;
right-click the test (or click its ⋯) ▸ **Run** to start it from there.

![A test's menu in the Folders panel, with Run](images/folders-run.png)

To share a result, send the run's link: anyone who can reach your rig can open
it ([others](teams-and-cloud.md#what-you-can-share)).

## Next steps

- [Check every board](check-every-board.md): scan a serial, run, pass/fail, a table of every board
- [Bring anything into Guppi](scripts.md): your board, a sensor, your own code
- [Have an AI agent write a test for you](openhtf-authoring-guide.md#have-an-ai-agent-write-it)
- [Do all of this from Python](python.md)

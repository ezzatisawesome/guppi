# Get started

Get Guppi reading your instruments live, then run a test against them.

## Before you begin

You need a computer on the bench, on the same network as your instruments:

- a Raspberry Pi 4 or 5, or any 64-bit Debian or Ubuntu machine
- a Windows 10 or 11 PC
- a Mac with Apple Silicon

## 1. Install Guppi

On Linux or a Raspberry Pi:

```
curl -fsSL https://github.com/ezzatisawesome/guppi/releases/latest/download/install.sh | sudo bash
```

On Windows, in PowerShell (not as administrator):

```
irm https://github.com/ezzatisawesome/guppi/releases/latest/download/install.ps1 | iex
```

On a Mac:

```
curl -fsSL https://github.com/ezzatisawesome/guppi/releases/latest/download/install-mac.sh | bash
```

It takes a few minutes. Open a new terminal when it's done.

## 2. Start the bench

```
guppi up
```

This starts the hub (web app) and the rack (instrument control). Open the app
at `http://localhost:8000` on the bench. On Linux, other computers use
`http://<hostname>.local:8000`; on Windows and Mac, see [Install](install.md).
Ctrl-C stops everything.

## 3. Connect your instruments

Plug in your USB, serial and GPIB instruments. Guppi finds them while it runs,
lists each in the terminal, and the app asks to add them:

```
  ✓  psu1      Keysight E36313A      found
```

For a network instrument, click the rig's name in the app header, choose
**Devices**, and scan or type its IP. Each instrument gets an id, like
`psu1`, that dashboards, the CLI and tests use. Not found? See
[Troubleshooting](troubleshooting.md#instruments-wont-connect).

## 4. Watch it live

**Devices** shows each one's newest readings. To plot them, choose
**New ▸ Data view** and click signals in the **Channels** panel. Press
**Record** to keep history.

## 5. Run your first test

A test is a Python file. Save this as `check_rail.py`:

```python
import openhtf as htf
from openhtf.util import units
from guppi import plugs

@htf.plug(psu=plugs.PSU1)
@htf.measures(htf.Measurement("vout").with_units(units.VOLT).in_range(4.9, 5.1))
def check_rail(test, psu):
    psu.set_voltage(1, 5.0)
    psu.set_output(1, True)
    test.measurements.vout = psu.measure_voltage(1)   # outputs go off when the run ends

test = htf.Test(check_rail)
```

Copy it to the bench and run it:

```
guppi put check_rail.py tests/check_rail.py
guppi run check_rail
```

The run records itself. Open the link it prints to see the verdict, the
measurement and every reading taken while it ran.

## Next steps

- [How a test runs](how-a-test-runs.md): watch, read the verdict, share the run.
- [Writing tests](openhtf-authoring-guide.md): measurements, prompts, sweeps.
- [Add a safety limit](rig-config.md#safety-abort-limits--safety)
- [Build a dashboard](dashboards.md#build-a-dashboard)
- [Upload data from another bench](uploading-data.md)
- [Write a driver](drivers.md) for an unsupported instrument
- [Let Claude or ChatGPT use your bench](cli.md#ai-apps)
- [Reach the bench from your laptop](install.md#the-cli-on-another-machine)

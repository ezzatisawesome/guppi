# Scripts on the rig

A Python script that runs `import guppi` joins the rig as a device while it
runs. Guppi records its readings, and the app and tests can change its
settings and press its buttons. It needs no `rig_config.yml` entry.

## 1. Install

Install into the script's own environment (Python 3.8+; a venv on a Pi),
never the rig's:

```
pip install guppi-py
```

`uv add guppi-py` works too. It's imported as `import guppi`; `pip install guppi`
is an unrelated project. With no internet, install the wheel that comes with
the rig: `pip install /opt/guppi/src/packages/guppi-py/dist/guppi_py-*.whl`.

## 2. Write the script

```python
import logging
import time

import guppi

knobs = guppi.params(open_psi=50.0, close_psi=45.0, auto=True)

@guppi.command
def vent(seconds: float = 2.0) -> str:
    set_valve(True); time.sleep(seconds); set_valve(False)
    return f"vented {seconds:g} s"

while True:
    psi = read_pressure()                      # your hardware, your code
    if knobs.auto and psi > knobs.open_psi:
        set_valve(True)
        logging.warning("opened at %.1f psi", psi)
    guppi.record(psi=psi, valve=valve_is_open())
    time.sleep(0.05)
```

A runnable copy is in `packages/guppi-py/examples/pressure_ctrl.py`.

| Call | Does |
|---|---|
| `guppi.record(psi=...)` | readings on the rig's clock; they plot, join runs, trip abort limits |
| `guppi.params(open_psi=50.0)` | settings, changeable live; numbers and on/offs are read every second like an instrument's; a restart resets them to the code's defaults |
| `@guppi.command` | a button; parameters become inputs, the return value is shown; `timeout_s=30` sets the wait |

Buttons run on their own thread; settings are applied in the order sent. `logging` lines the script lets through (WARNING and up by default) and tracebacks go to the `pressure_ctrl.log` channel. Values are numbers, bools or strings.

## 3. Run it

```
python pressure_ctrl.py
```

It is device `pressure_ctrl` until it stops. With no rig in reach, params keep
their defaults and the newest 20,000 readings wait. Reach it by path:

- Dashboards: `pressure_ctrl.psi`
- CLI: `guppi set pressure_ctrl.open_psi 44`, `guppi send pressure_ctrl.vent seconds=1`
- Tests: `plugs.PRESSURE_CTRL.vent(seconds=1)` (or `vent(1)`) returns
  `"vented 1 s"` when it's done; `actuate("pressure_ctrl.auto", False)` sets a
  setting and reads it back. A test that starts before the script waits up to
  10 s for it.

## Environment variables

| Variable | Where | Default | Sets |
|---|---|---|---|
| `GUPPI_NAME` | script | file name | device name |
| `GUPPI_HOST` | script | `127.0.0.1` | rack address |
| `GUPPI_PORT` | script | `8081` | rack's script port |
| `GUPPI_DISABLE` | script | | `1` turns guppi off |
| `GUPPI_SCRIPTS_HOST` | rack | `RACK_HOST`, else `127.0.0.1` | script port's listen address |
| `GUPPI_SCRIPTS_PORT` | rack | `8081` | script port; must differ from `RACK_PORT` |

For a script on another machine, set `GUPPI_SCRIPTS_HOST=0.0.0.0` on the rack
and `GUPPI_HOST` on the script. The port has no auth; use a trusted network.

## Limits

These are skipped and logged once; the script keeps running:

- A value whose type differs from that name's first value.
- A command or setting named like a driver method (`connect`, `measure`,
  `invoke`, `drain`, ...).

Text over 64 KB is truncated. An invalid `timeout_s` becomes 30 s. A command
still running past its timeout from an earlier call refuses new calls until it
returns.

A name already used by a running copy or an instrument refuses the script.
Set another `GUPPI_NAME`.

## Next steps

- [Write a driver](drivers.md)
- [Writing tests](openhtf-authoring-guide.md)

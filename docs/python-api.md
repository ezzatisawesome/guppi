# Python API

Every Python call Guppi has, by what you're doing. There are three places you
use Python:

| You're writing | It starts with | Walkthrough |
|---|---|---|
| A test that Guppi runs | `from guppi import rig, plugs` | [Write a test](openhtf-authoring-guide.md) |
| A script that drives a rig, from your laptop or the rig's box | `rig = guppi.connect("bench.local")` | [Control the rig with Python](python.md) |
| Your own program, shown in Guppi like an instrument | `guppi.telemetry(temp=21.4)` | [Bring anything into Guppi](scripts.md) |

The last two need `pip install guppi-py`. A test doesn't: Guppi runs it with
its own Python.

## In a test

```python
import openhtf as htf
from openhtf.util import units

from guppi import rig, plugs


@htf.plug(psu=plugs.PSU1)                      # the supply with id psu1
@htf.measures(htf.Measurement("vout").with_units(units.VOLT).in_range(4.9, 5.1))
def check_rail(test, psu):
    psu.set_current(1, 0.5)                    # current limit first
    psu.set_voltage(1, 5.0)                    # the instrument's own calls
    rig.set("psu1.1.output", True)             # or set anything by name
    test.measurements.vout = rig.wait_for("psu1.1.voltage")


test = htf.Test(check_rail)
```

<!-- gen:python-api-guppi -->
### Read, change and wait for readings

| Call | What it does |
| --- | --- |
| `rig.read(path)` | A reading's current value, live from the instrument: `rig.read("psu1.1.voltage")`. |
| `rig.set(path, value)` | Change a setting and return the value read back: `rig.set("psu1.1.current", 1.0)`. |
| `rig.send(path, **params)` | Run an instrument command: `rig.send("scope1.arm")`. |
| `rig.wait_for(path, *, equals=None, above=None, below=None, at_least=None, until=None, timeout_s=10.0, reason=None)` | Wait for a new reading of `path` that meets every condition given, and return it. |
| `rig.note(text, t=None)` | Add a note to the rig's timeline, now or at time `t`, and return that time. |
| `rig.hold(seconds, paths=None, every_s=1.0, each=None)` | Wait `seconds`, reading `paths` every `every_s`; returns the samples. |

### Use your instruments

| Call | What it does |
| --- | --- |
| `guppi.plugs` | Your instruments, by id in capitals: `plugs.PSU1` is `psu1`. |

### Wait

| Call | What it does |
| --- | --- |
| `sleep(seconds)` | Wait `seconds`; pressing Stop ends the wait at once. |
| `progress(done, total, unit='steps')` | Say how far your loop has got (`progress(i + 1, len(rows))`), so the run shows when the step will end and warns early when it would outrun its `timeout_s`. |

### Ask the operator

| Call | What it does |
| --- | --- |
| `prompt(text, kind='confirm', timeout_s=None)` | Ask the operator a question and wait for the answer, in the app or in `guppi run`. |

### Keep the bench safe

| Call | What it does |
| --- | --- |
| `arm_guard(path, op, threshold, min_duration=0.0, scope='run', stale_s=None)` | Stop the run if a reading goes past a limit, such as a chamber's pressure or a pack's voltage; returns the limit's ids. |
| `disarm_guard(ids)` | Remove limits this run set: the ids `arm_guard` returned (or one). |
| `safe_shutdown(only=None)` | Turn every output off now, in the bench's safe order. |
| `reconnect_now(device, timeout_s=15.0)` | Reconnect a device (its id or plug) now, and wait until it works. |

### Save more with the run

| Call | What it does |
| --- | --- |
| `capture_artifact(path, waveform, phase=None)` | Save a captured waveform with the run: `{"v": [...], "sample_rate": ...}`. |

### Run settings and errors

| Call | What it does |
| --- | --- |
| `param(name, default=None)` | A value you choose when you start the run, with a default: `CH = param("ch", 1)` at the top of the file. |
| `WaitFailed` | `rig.wait_for(..., reason=...)` saw readings, but never the one it waited for: the run FAILs. |
<!-- /gen:python-api-guppi -->

## From a script

```python
import guppi

rig = guppi.connect("bench.local")              # the rig's name or address
print(rig.read("psu1.1.voltage"))               # a reading, now
rig.set("psu1.1.voltage", 5.0)                  # change a setting
result = rig.run("check_rail", serial="SN-0042")   # run a test on board SN-0042
print(result.passed, result.measurements)
```

<!-- gen:python-api-guppi-remote -->
| Call | What it does |
| --- | --- |
| `connect(hub=None, rig=None, token=None, timeout_s=30.0)` | Connect to a rig: with no arguments, the one saved by `python -m guppi use` or the `guppi` CLI's `guppi use` (on the rig's box, itself). |
| `rig.signals(filter=None)` | Every reading, setting and command the rig has (`path`, `unit`, `kind`); `filter` narrows. |
| `rig.read(path)` | A reading's current value, live from the instrument: `rig.read("psu1.1.voltage")`. |
| `rig.history(paths, since='1h', until='now', raw=False)` | Stored readings over a window, oldest first: `{path, t, value, unit, v_min, v_max}` per row. |
| `rig.set(path, value)` | Change a setting and return the value read back: `rig.set("psu1.1.current", 1.0)`. |
| `rig.send(path, **params)` | Run an instrument command: `rig.send("scope1.arm")`. |
| `rig.wait_for(path, *, equals=None, above=None, below=None, at_least=None, until=None, timeout_s=10.0, reason=None)` | Wait for a new reading of `path` that meets every condition given, and return it. |
| `rig.note(text, t=None)` | Add a note to the rig's timeline, now or at time `t`, and return that time. |
| `rig.run(test, serial=None, params=None, tags=(), title=None, wait=True, timeout_s=None)` | Run a saved test (`check_rail`) and wait for its `Result`; `wait=False` returns its id. |
| `rig.wait(run_id, timeout_s=None)` | Block until run `run_id` ends and return its `Result`; rides out hub blips. |
| `rig.answer(prompt_id, response)` | Answer the running test's question (`"ok"`, or the value asked for); False if someone was first. |
| `rig.abort()` | Stop the running test; its teardown runs, then every output goes off. |
| `Result` | A finished run: `status` is pass, fail, error, aborted or partial. Also `.passed`, `.measurements` (name to value), `.phases`, `.error`, `.id`. |
<!-- /gen:python-api-guppi-remote -->

Good to know:

- `rig.read` returns `None` when the setting doesn't apply in the instrument's
  current mode.
- `rig.set` returns the value read back from the instrument.
- `rig.history` returns up to 2,000 rows per reading, averaged over the
  window; `raw=True` returns up to 100,000 samples.
- `rig.send` waits up to 2 minutes, for slow commands like a scope's autoscale.
- A failure raises `guppi.GuppiError`, with the reason and the HTTP status in
  `.status`.
- `connect()` with no arguments uses `GUPPI_HUB`, then the rig saved with
  `python -m guppi use bench.local` (or the CLI's `guppi use`), then this
  computer. `GUPPI_TOKEN` or the CLI's sign-in supplies the login.

## In your own program

```python
import guppi

knobs = guppi.settings(setpoint=25.0)  # a setting you can change in the app

@guppi.command
def reset() -> str:                     # a button in the app
    return "done"

guppi.telemetry(temp=21.4)              # a reading
```

<!-- gen:python-api-guppi-py -->
| Call | What it does |
| --- | --- |
| `telemetry(values=None, /, **more)` | Send readings, stamped now: `telemetry(psi=52.1, valve=True)` or `telemetry({"ch.1": 52.1})`. |
| `settings(**defaults)` | Declare settings with their starting values and get them back live: `knobs = guppi.settings(open_psi=50.0)`, then read `knobs.open_psi`. |
| `command(fn=None, *, timeout_s=None, label=None)` | Make a function a button in the app: `@guppi.command`. |
<!-- /gen:python-api-guppi-py -->

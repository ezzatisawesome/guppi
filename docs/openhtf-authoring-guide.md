# Write a test

A test is a short Python file in the rig's `tests/` folder: it sets your
instruments, measures, and checks each value against its limits. You don't have
to write it yourself: [an AI agent can write it](#have-an-ai-agent-write-it) from a
sentence like "check the 5 V rail stays between 4.9 and 5.1 V".

## Test, button or script?

| Use | When | Pass/fail |
|---|---|---|
| Test | A check you rerun, with limits on each value | Yes: PASS when every value is inside its limits |
| [Button](sequences.md) | Steps run from a dashboard, written in JavaScript | A result (PASS, FAIL, ERROR, ABORTED), but no limits |
| [Your own Python program](scripts.md) | Code that runs all the time and shows up on the Devices page | No |
| [A Python script](python.md) | One-off steps from your laptop | No |

## The loop

![Write, check, upload, run, read the verdict, then change and repeat](images/test-loop.svg)

You need a rig ([Get started](getting-started.md)) and the `guppi` command. On
the rig's box (the computer your instruments plug into) you have it; on your laptop, install it first
([The CLI on another machine](install.md#the-cli-on-another-machine)), then run
`guppi use bench.local`. Write `check_rail.py` ([the smallest test](#1-write-the-smallest-test)) or
[have an AI agent write it](#have-an-ai-agent-write-it), then:

```
guppi test check check_rail.py     # check it; powers nothing
guppi put check_rail.py tests/check_rail.py
guppi run check_rail               # PASS or FAIL, and a link
```

Check before you upload: an upload replaces the rig's copy and isn't checked.
On the rig's box, save straight to `~/guppi-workspace/tests/` and skip the
upload. `guppi catalog psu1 --docs` lists every call `psu` accepts. In the
test, the instrument with id `psu1` is `plugs.PSU1`. Change the
limits (the `@htf.measures` lines) and repeat; every run stacks under the test
in the app's **Folders** panel.

## Have an AI agent write it

Any AI coding agent that can run commands (Claude Code, Codex, Cursor, …) can
write, check and run a test through the `guppi` CLI.

1. Give it Guppi's skills, the instructions it reads: `guppi skills install`
   puts them where Claude Code looks; `guppi skills install --dir <folder>`
   puts them where your agent looks.
2. Ask, for example: "Write a Guppi test that sets psu1 to 5 V, 1 A limit, and
   checks the output is 4.9–5.1 V, then run it."

The agent finds the names, checks and uploads the file ([the loop](#the-loop)).
Before any run that powers hardware it should show you the steps and limits and
wait for your go.

To fix a failing test, ask: "Run 69958239 failed; find out why and fix the
test." The agent reads the run's log and data, then edits and re-checks the file.

## 1. Write the smallest test

```python
import openhtf as htf
from openhtf.util import units
from guppi import plugs

@htf.plug(psu=plugs.PSU1)
@htf.measures(htf.Measurement("vout").with_units(units.VOLT).in_range(4.9, 5.1))
def check_rail(test, psu):
    psu.set_current(1, 0.5)    # channel 1; current limit first
    psu.set_voltage(1, 5.0)
    psu.set_output(1, True)
    test.measurements.vout = psu.measure_voltage(1)

test = htf.Test(check_rail)
```

Each function is one step of the test (OpenHTF calls it a **phase**), shown as
one bar in the Runs panel.

1. **Define one module-level `htf.Test`.** The rack (Guppi's program on the
   rig's box) runs it; don't call
   `execute()`. `htf.PhaseGroup`, `htf.Subtest`, `PhaseOptions` and
   `test.configure(...)` all work.
2. **Bind hardware with `@htf.plug(name=plugs.DEVICE_ID)`.** `id: psu1` in
   `rig_config.yml` is `plugs.PSU1`.
3. **Declare limits in `@htf.measures`.** The Runs panel shows them from the start.

`guppi test check check_rail.py` checks the file (and, with a rig
reachable, every plug and path); `guppi run check_rail` runs it.

### Rules the rack enforces

- A phase times out after 3 minutes and later phases are skipped. Raise it
  with `@htf.PhaseOptions(timeout_s=...)`.
- A declared measurement left unset fails its phase.
- `test.logger.info(...)` writes the test's log.
- One phase per channel: put `@htf.PhaseOptions(name="check_ch{ch}")` on
  `def check_ch(test, psu, ch)`, then
  `htf.Test(check_ch.with_args(ch=1), check_ch.with_args(ch=2))`. Measurement names take `{ch}` too.
- The rack loads the module before anything is energized: keep module-level
  code free of side effects, or a failure there fails the run at start.
- `__file__` is the script's path; build data paths from `Path(__file__).parent`
  (relative paths resolve against the rack's working directory).
- Sibling helper modules import directly and reload every run.
- The rack process is long-lived: stop any thread, server or socket you start
  in the phase's `finally`.

## 2. Use a plug

A plug is the instrument, handed to your test step already connected. `@htf.plug(psu=plugs.PSU1)` hands the
device with id `psu1` (uppercased) to the phase as `psu`; then
`psu.set_voltage(1, 5.0)`.
`guppi catalog psu1 --docs` lists its methods and setup order.

- **Devices are long-lived.** State persists into the next phase and run; Guppi
  never disconnects between phases.
- **A plug connects on first use**, so the file loads even when the board under
  test (the DUT) is off.
- **Every write is read back.** A value that didn't take raises
  `SetpointMismatch` or `ReadbackMismatch` within about a second.
- **Nothing switches mode for you.** Call `load.set_mode(ch, "CC")` before
  `load.set_current(...)`; a setting for another mode is refused.
- **`measure_*` returns the newest streamed reading** if it came after the
  device's last command; otherwise it queries the instrument. To ask the
  instrument now, use `rig.read("psu1.1.current")`; to wait for the next new
  reading, `rig.wait_for("psu1.1.current")`.

An instrument added with your own program ([how](scripts.md)) is a plug too: settings and buttons are
methods (`plugs.PRESSURE_CTRL.vent(seconds=1)`), readings are paths.

## 3. The `guppi` API

Import everything from `guppi`. Run outside Guppi (plain `python`), `sleep` is `time.sleep`,
`param` returns its default, and helpers that act on the run raise `RuntimeError`.
The ones you'll use most:

- `plugs.PSU1`: the plug for the rig device with id `psu1`.
- `rig.read(path)`, `rig.set(path, value)`, `rig.send(path, …)`: read, change
  or press anything by name, the same as in a [script](python.md).
- `rig.wait_for(path, above=…, reason=…)`: wait for a new reading that meets a
  condition (`above`, `below`, `equals`, `at_least`). With a `reason`, a wrong
  reading fails the test.
- `sleep(s)`: a wait that a stop can interrupt. Use it for every wait.
- `prompt(text)`: ask the operator ([§5](#5-ask-the-operator)).
- `arm_guard(path, op, threshold)`: an abort limit on any signal ([§6](#6-stay-safe)).
- `param(name, default)`: a run parameter, set with `guppi run … --param name=value`.

Every other helper (`rig.hold`, `rig.note`, `safe_shutdown`, …) and its
signature: [Python API](python-api.md).

## 4. Measure a value

Declare the limit in the decorator; assign the value in the body.

```python
import openhtf as htf
from openhtf.util import units
from guppi import plugs

@htf.plug(psu=plugs.PSU1)
@htf.measures(
    htf.Measurement("vout").with_units(units.VOLT).in_range(4.9, 5.1),
    htf.Measurement("recovered").equals(True),
)
def characterize(test, psu):
    test.measurements.vout = psu.measure_voltage(1)
    test.measurements.recovered = psu.measure_voltage(1) > 4.5
```

- **Keep values scalar.** A list becomes a string: reduce it (`min`, `max`, a
  boolean) and store the series with `capture_artifact`.
- **Put each limit in `.in_range()` or `.equals()`**, never in a comment or prompt.
- **Reuse names across tests** (`overcurrent`, `trip_a`): each is a timeline pin.
- `.with_default(v)` records `v` if the phase never sets a value.

## 5. Ask the operator

`prompt()` blocks until someone answers in the CLI or the Runs panel.

```python
from guppi import prompt

prompt("Confirm the DUT is bolted to the cold plate")         # → True
soc = prompt("Enter the measured pack SoC (%)", kind="input") # → the string
prompt("Trigger the transient, then continue", kind="action") # → True
```

`confirm` and `action` only ever return `True`. For a question with a yes
or no answer, use `kind="yesno"`: it returns `True` or `False`. To stop on a
"no", raise:

```python
if not prompt("Is the board connected?", kind="yesno"):
    raise RuntimeError("operator: board not connected")  # ERROR; outputs go off
```

Prompt only when a human must act.
`timeout_s` raises `TimeoutError`. To record the board under test, don't prompt
for its serial: pass `--serial` or scan it into the run pill
([The board's serial](how-a-test-runs.md#the-boards-serial)).

## 6. Stay safe

Guppi is safe by default:

- **Every output turns off when a run ends**, however it ends, and Guppi checks it.
  Chambers, heaters, gas flow and vacuum stay on after a pass or fail and go safe
  on an abort (`safe_at` in `rig_config.yml` changes that).
- **Set the current limit first** in every step that powers something.
- **Add an abort limit** for anything that must never go past a value; it stops the run.

The details:

| Protection | What it does | Where |
|---|---|---|
| Instrument limit | The instrument's own current limit, OCP and OVP | Set first in the step |
| Abort limit | Trips, makes the bench safe, ends the run | `safety.abort_limits`, or `arm_guard()` |
| Off at the end | Every output off when the run ends, however it ends | Automatic |

```python
import openhtf as htf
from guppi import arm_guard, plugs, sleep

@htf.plug(psu=plugs.PSU1)
@htf.measures(htf.Measurement("peak_current"))
def stress(test, psu):
    psu.set_current(1, 5.0)                                   # instrument limit
    arm_guard("psu1.1.current", ">", 5.5, min_duration=0.2)  # abort limit
    psu.set_voltage(1, 5.0)
    psu.set_output(1, True)
    sleep(0.5)
    test.measurements.peak_current = psu.measure_current(1)
```

A guard works on any signal and either direction. To stop when a battery
sags: `arm_guard("bat.voltage", "<", 3.0, min_duration=0.5)`.

Outputs need no `try`/`finally` (threads and sockets you start still do): at
run end the rack turns every output off in the
rig's order and reads it back; one left on fails the run (`outputs_left_on`).
Actuators marked `safe_at: abort` in `rig_config.yml` (chambers, gas flow)
stay as they are after a pass or fail; only an abort makes them safe. Nothing powers down between phases.

- Mid-run power-down: `safe_shutdown(only="psu1")`. `only` takes a device id, an
  output (`"psu1.2"`), a list of those, or `"run"` (every device this test
  uses). Read the DUT before it.
- Use `sleep()`, not `time.sleep()`: a stop can't interrupt a blocking call. A
  phase still running 10 s after a stop gets the rig de-energized.
- Guards disarm at run end (`scope="phase"`: phase end). A trip latches until
  `guppi safety clear`. Bidirectional supplies read negative when sinking: one
  guard per direction. Permanent guards go in
  [`rig_config.yml`](rig-config.md#safety-abort-limits--safety).
- A source in current limit below half its setpoint for 1 s trips the rig
  ([`short_guard`](rig-config.md#devices)).

A power loss bypasses all software, so instrument limits are not optional.

To cap a supply for everyone, tests and clicks in the app alike, give the device
`channel_limits` in `rig_config.yml`, one entry per output; Guppi refuses any
setting above them:

```yaml
    - id: psu1
      type: SimPSU
      channel_limits: [{ voltage_max: 6.0, current_max: 1.0 }]
```

## 7. Capture fast signals

Polling tops out between a few Hz and 100 Hz, by instrument; faster reads
return duplicates. For transients, inrush or ripple, capture on the instrument
and read the trace back once.

```python
import openhtf as htf
from guppi import plugs

@htf.plug(scope=plugs.SCOPE1)
def capture_transient(test, scope):
    scope.arm()                                        # single shot
    assert scope.wait_for_trigger(10)["triggered"], "scope never triggered"
    scope.capture_waveform(1, max_points=100_000)
```

Scope-plug captures (`capture_waveform`, `capture_screenshot`) are kept with the
run, placed at the trigger. `scope.verify_channel(ch, expected_v)` checks a
channel reads a known voltage first: it returns the reading, or stops the test
with the likely cause (a 10x miss means the probe setting in the scope is wrong).

A DC level needs no trigger: read the scope's own measurement, the same name on
every make. Tick `1.vavg` (channel 1's mean) in the scope's **Readings** grid
once, or list it under the scope's `measurements` in `rig_config.yml`
([all names](rig-config.md#scope-measurements)), then in the test:
`test.measurements.vrail = scope.measure("1.vavg")`.

For any other series, `capture_artifact` takes
`{"v": [floats], "sample_rate": float, "t0": float, "unit": "V"}` (`t0`, `unit`
optional). Only `v` is stored; the axis is rebuilt from `t0`, `sample_rate` and
length. No `"v"` raises `KeyError`. One series per metric.

## 8. Sweeps and resume

```python
import openhtf as htf
from openhtf.util import units
from guppi import capture_artifact, plugs, progress, rig, sleep

@htf.plug(psu=plugs.PSU1, load=plugs.LOAD1)
@htf.measures(htf.Measurement("vout_min").with_units(units.VOLT).in_range(4.9, 5.1))
def characterize(test, psu, load):
    psu.set_current(1, 2.0)                        # limit first
    psu.set_voltage(1, 20)                         # the first point, before turning on
    load.set_mode(1, "CC")                         # nothing switches mode for you
    psu.set_output(1, True)
    load.set_output(1, True)
    points = [(vin, iout) for vin in [20, 28, 36] for iout in [0.5, 1.0]]
    vout = []
    for i, (vin, iout) in enumerate(points):
        psu.set_voltage(1, vin)
        load.set_current(1, iout)
        sleep(0.2)                                 # let it settle
        v = rig.wait_for("load1.1.voltage")         # the board's output
        vout.append(v)
        rig.note(f"vin={vin} V, iout={iout} A: vout={v:.3f} V")
        progress(i + 1, len(points))
    capture_artifact("sweep.characterize.vout",   # x is the point number
                     {"v": vout, "sample_rate": 1.0, "unit": "V"}, phase="characterize")
    test.measurements.vout_min = min(vout)
```

- A sweep is a plain `for` loop: set, `sleep` to settle, read. `rig.note` puts
  each point on the timeline as it completes, so a stop keeps every point; an
  end-of-phase `capture_artifact` exists only if the phase finishes.
- `progress(i, n)` shows how far along the run is.
- To average each point over 2 s, read
  `rig.hold(2, "load1.1.voltage").summary()["load1.1.voltage_mean"]` in place of
  `rig.wait_for`.
- 1-D sweep: set the artifact's axis with `t0` and `sample_rate`
  (`t0` is the first setpoint, `sample_rate` is 1/step: `t0=20, sample_rate=1/20`
  gives 20, 40, … 100).
- **Timeout:** size it above the worst case:
  `@htf.PhaseOptions(timeout_s=N_POINTS * PER_POINT_BUDGET_S + 900)`.
- **Multi-hour runs:** drivers don't retry. A transport timeout raises
  `VisaIOError`, a rejected value `ValueError`. Retry once after a short delay
  (never on `ValueError`), record NaN for a failed read, and raise after about
  five consecutive failures.
- **Resume:** `guppi run <name> --resume-from <phase>` runs from that top-level
  phase on, as a new run. Make each phase start from, or re-establish,
  the state the previous one left.

## 9. Avoid silent failures

- **Power up source, DUT, sink.** The rack tears down in reverse.
- **Set every instrument setting you depend on.** A front-panel current limit
  folds back the supply without an error; a load's Von, slew rates and
  protection are unknown until set.
- **Prove the stimulus by measurement:** wait for the reading instead of a
  fixed sleep. After `psu.set_output(1, True)`:
  `rig.wait_for("psu1.1.current", at_least=0.05, reason="board drawing current")`.
- **Nothing happens and nothing errors?** Check upstream: supply, limit, mode,
  readbacks, then the DUT.

## Next steps

- [Example tests](https://github.com/ezzatisawesome/guppi/tree/main/docs/public/examples/tests) to copy: a rail check and a sweep.
- [Run a test](how-a-test-runs.md): run, watch and read the verdict.
- [Write a driver](drivers.md): the code behind each plug.
- [Configure your rig](rig-config.md): device ids and abort limits.
- [CLI reference](cli.md): `guppi run`, `--step`, `--resume-from`.

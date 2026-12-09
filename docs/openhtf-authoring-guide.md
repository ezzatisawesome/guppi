# Writing tests

A Guppi test is a plain OpenHTF file in the rig's workspace under `tests/`.
For the run loop itself, see [How a test runs](how-a-test-runs.md).

## 1. Write the smallest test

```python
import openhtf as htf
from openhtf.util import units
from guppi import plugs

@htf.plug(psu=plugs.PSU1)
@htf.measures(htf.Measurement("vout").with_units(units.VOLT).in_range(4.9, 5.1))
def check_rail(test, psu):
    psu.set_voltage(1, 5.0)
    psu.set_output(1, True)
    test.measurements.vout = psu.measure_voltage(1)

test = htf.Test(check_rail)
```

1. **Define one module-level `htf.Test`.** The rack runs it; don't call
   `execute()`. `htf.PhaseGroup`, `htf.Subtest`, `PhaseOptions` and
   `test.configure(...)` all work.
2. **Bind hardware with `@htf.plug(name=plugs.DEVICE_ID)`.** `id: psu1` in
   `rig_config.yml` is `plugs.PSU1`.
3. **Declare limits in `@htf.measures`.** The Runs panel shows them from the start.

`guppi test check tests/check_rail.py` checks the file (and, with a rig
reachable, every plug and path); `guppi run check_rail` runs it.

### Loading rules

- The rack loads the module before anything is energized: keep module-level
  code free of side effects, or a failure there fails the run at start.
- `__file__` is the script's path; build data paths from `Path(__file__).parent`
  (relative paths resolve against the rack's working directory).
- Sibling helper modules import directly and reload every run.
- The rack process is long-lived: stop any thread, server or socket you start
  in the phase's `finally`.

## 2. Use a plug

A plug is the live, connected driver: `psu.set_voltage(1, 5.0)`.
`guppi catalog psu1 --docs` lists its methods and setup order.

- **Devices are long-lived.** State persists into the next phase and run; Guppi
  never disconnects between phases.
- **A plug binds at first use**, so a test loads while its DUT is unpowered.
- **Every write is read back.** A value that didn't take raises
  `SetpointMismatch` or `ReadbackMismatch` within about a second.
- **Nothing switches mode for you.** Call `load.set_mode(ch, "CC")` before
  `load.set_current(...)`; a setting for another mode is refused.
- **`measure_*` returns the newest streamed reading** taken after the device's
  last command, else queries. `fresh=True` waits for a newer one:
  `psu.measure("1.current", fresh=True)`.

A [script on the rig](scripts.md) is a plug too: settings and buttons are
methods (`plugs.PRESSURE_CTRL.vent(seconds=1)`), readings are paths.

## 3. The `guppi` API

Import everything from `guppi`. Off the rack, `sleep` is `time.sleep`,
`param` returns its default, and helpers that act on the run raise `RuntimeError`.

| Name | What it does |
|---|---|
| `plugs.PSU1`, … | The plug for each rig device, by config id. |
| `sleep(s)` | `time.sleep` that a stop interrupts. Use it for every wait. |
| `param(name, default)` | A run parameter, read at module level: `CH = param("ch", 1)`, set with `--param ch=2`. An unknown `--param` fails the start. |
| `prompt(text, kind="confirm", timeout_s=None)` | Ask the operator (§5). |
| `safe_shutdown(only=None)` | Safe-state outputs mid-run: all, a device, an output (`"psu3.2"`), a list, or `"run"` (devices the script bound). Raises `DeEnergizeError` if one stays on. |
| `arm_guard(path, op, threshold, min_duration=0.0, scope="run", stale_s=None)` / `disarm_guard(ids)` | Arm an abort limit on any signal (§6), returning ids; disarm early. |
| `require(path, value, timeout_s=10.0, reason=None)` | Wait for a fresh reading equal to `value`. Raises `RequirementError`. |
| `require_flow(path, minimum, timeout_s=10.0, reason=None)` | Same, for `abs(value) >= minimum`. Call it after every turn-on. |
| `wait_until(path, predicate, timeout=10.0, interval=0.2)` | Read until `predicate(value)`. Raises `TimeoutError`. |
| `wait_fresh(path, timeout=10.0)` / `reading(path)` | First reading streamed after the call / newest as `{value, t, age_s}`. |
| `actuate(cap, params=None, readback=None, expect=None, timeout_s=2.0, **kw)` | Write and read back: `actuate("dut1.P0_0.set_value", enabled=True, readback="dut1.P0_0.value")`. `actuate(setting_path, value)` acts like `guppi set`. |
| `reconnect_now(device, timeout=15.0)` | Reconnect now, e.g. after powering its supply. `False` on timeout. |
| `grid(**axes)` / `sweep(...)` | Build and run a setpoint matrix (§8). |
| `hold(s, sample_fn=None, period_s=1.0)` | Hold `s` seconds, sampling; `.summary()` gives mean/min/max. |
| `progress(done, total, unit="steps")` | Report loop progress so the run warns before `timeout_s`. |
| `capture_artifact(path, waveform, phase=None)` | Store a uniform series with the run (§7). |
| `note(text, t=None)` | Pin a note to the rig's timeline. |
| `stream(measurement)` | Also plot a measurement as `test.<name>` (same as `.stream()`); only for a real time series. |

## 4. Measure a value

Declare the limit in the decorator; assign the value in the body.

```python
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
prompt("Confirm the DUT is bolted to the cold plate")         # → True
soc = prompt("Enter the measured pack SoC (%)", kind="input") # → the string
prompt("Trigger the transient, then continue", kind="action") # → True
```

Prompt only when a human must act. `timeout_s` raises `TimeoutError`.

## 6. Stay safe

| Layer | Mechanism | Where |
|---|---|---|
| L0 | The instrument's own current, OCP and OVP limits | First in the phase, or `rig_config.yml` |
| L1 | Abort limit: trips, safe-states the bench, ends the run | `safety.abort_limits`, or `arm_guard()` |
| L2 | Safe state when the run ends, however it ends | Automatic |

```python
@htf.plug(psu=plugs.PSU1)
@htf.measures(htf.Measurement("peak_current"))
def stress(test, psu):
    psu.set_current(1, 5.0)                                   # L0
    arm_guard("psu1.1.current", ">", 5.5, min_duration=0.2)  # L1
    psu.set_voltage(1, 5.0)
    psu.set_output(1, True)
    sleep(0.5)
    test.measurements.peak_current = psu.measure_current(1)
```

No `try`/`finally` needed: at run end the rack turns every output off in the
bench's order and reads it back; one left on fails the run (`outputs_left_on`).
A pass or fail leaves `safe_at: abort` actuators (chambers, gas flow) as they
are. Nothing powers down between phases.

- Mid-run power-down: `safe_shutdown(only=...)`. Read the DUT before it.
- Use `sleep()`, not `time.sleep()`: a stop can't interrupt a blocking call. A
  phase still running 10 s after a stop gets the rig de-energized.
- Guards disarm at run end (`scope="phase"`: phase end). A trip latches until
  `guppi safety clear`. Bidirectional supplies read negative when sinking: one
  guard per direction. Permanent guards go in
  [`rig_config.yml`](rig-config.md#safety-abort-limits--safety).
- A source in current limit below half its setpoint for 1 s trips the rig
  ([`short_guard`](rig-config.md#devices)).

A power loss bypasses all software, so L0 limits are not optional.

## 7. Capture fast signals

Polling tops out between a few Hz and 100 Hz, by instrument; faster reads
return duplicates. For transients, inrush or ripple, capture on the instrument
and read the trace back once.

```python
@htf.plug(scope=plugs.SCOPE1)
def capture_transient(test, scope):
    scope.wait_for_trigger(10)
    scope.capture_waveform(1, max_points=100_000)
```

Scope-plug captures (`capture_waveform`, `capture_screenshot`) are kept with the
run, placed at the trigger. `scope.verify_channel(ch, expected_v)` checks a
channel reads a known voltage first; a 10x miss is the probe setting.

For any other series, `capture_artifact` takes
`{"v": [floats], "sample_rate": float, "t0": float, "unit": "V"}` (`t0`, `unit`
optional). Only `v` is stored; the axis is rebuilt from `t0`, `sample_rate` and
length. No `"v"` raises `KeyError`. One series per metric.

## 8. Sweeps and resume

```python
@htf.plug(psu=plugs.PSU1, load=plugs.LOAD1)
@htf.measures(htf.Measurement("vout_min").with_units(units.VOLT).in_range(4.9, 5.1))
def characterize(test, psu, load):
    rows = sweep(
        grid(vin=[20, 28, 36], iout=[0.5, 1.0]),   # first axis outer
        apply=lambda p: (psu.set_voltage(1, p["vin"]), load.set_current(1, p["iout"])),
        measure=lambda p: {"vout": psu.measure_voltage(1)},
        settle_s=0.2,
    )
    vout = [r["values"]["vout"] for r in rows]
    capture_artifact("sweep.characterize.vout",   # multi-axis grid: x is the row index
                     {"v": vout, "sample_rate": 1.0, "unit": "V"}, phase="characterize")
    test.measurements.vout_min = min(vout)
```

- `sweep` returns `[{point, values, t_ms}, ...]`. `on_point=(point, values)`
  runs after each point; return `False` to stop.
- Each point is recorded as it completes, so a stop keeps every point; an
  end-of-phase `capture_artifact` exists only if the phase finishes. Every key
  in a point dict is stored: keep bookkeeping out.
- 1-D sweep: set the artifact's axis with `t0` and `sample_rate`
  (`t0=20, sample_rate=1/20` for 20, 40, … 100).
- **Timeout:** OpenHTF times a phase out after 180 s and skips later phases.
  Size it above the worst case: `@htf.PhaseOptions(timeout_s=N_POINTS * PER_POINT_BUDGET_S + 900)`.
- **Multi-hour runs:** drivers don't retry. A transport timeout raises
  `VisaIOError`, a rejected value `ValueError`. Retry once after a short delay
  (never on `ValueError`), record NaN for a failed read, and raise after about
  five consecutive failures.
- **Resume:** `guppi run <name> --resume-from <phase>` runs from that top-level
  phase on, as a new execution. Make each phase start from, or re-establish,
  the state the previous one left.

## 9. Drive an MP4300 solar array simulator

The `KeysightMP4300` driver makes each installed module a PV-curve channel;
`guppi catalog sas1 --docs` lists every method.

| Model | V max | I max | P max | Sink max |
|---|---|---|---|---|
| MP4361A | 160 V | 10 A | 1000 W | −10 A |
| MP4362A | 130 V | 8 A | 1000 W | −0.5 A (source only) |
| MP4351A | 160 V | 10 A | 1400 W | −10 A |
| MP4352A | 80 V | 20 A | 1400 W | −20 A (unconfirmed) |

Modules are detected with `*RDT?` at connect; `module_limits` in `rig_config.yml` overrides.

- **Setup order:** mode, `set_sas_bandwidth` (match the DUT's input stage, or
  the loop can oscillate), curve, `set_ocp`/`set_ovp` (OCP in SAS mode only),
  `set_power_limit` (frame power past FPL drops every output), output.
  `set_diode_mode` resets the module: set it during setup. Guard
  `arm_guard("sas1.frame_faulted", ">=", 1)`.
- **Curves:** `set_sas_curve(ch, SasCurve(voc, isc, vmp, imp))`
  (`from devices.psu.keysight_mp4300 import SasCurve`) raises `ValueError`
  before writing on a negative value, `vmp > voc`, `imp > isc`, `isc` below
  max(0.1 % of module I max, 10 mA), or past module limits, and raises after
  writing if the mainframe rejects it. Only the mainframe checks
  `0.01 ≤ (isc − imp) / (voc − vmp) ≤ 4.153892` A/V and `imp > isc × (1 − vmp / voc)`.
- **Irradiance:** program a full-sun curve once, then sweep
  `set_current_scale(ch, pct)` (100 % = 1000 W/m², settle ~0.3 s for SAS plus
  MPPT re-track); `set_voltage_scale` models temperature. Scales take 1–100 %;
  turn the output off for zero. Below `1 / ((isc − imp) / (voc − vmp))` percent
  the mainframe keeps the old curve.
- **Trips latch** across runs while `output` still reads 1. Check
  `protection_tripped` before turn-on; `clear_output_protection(ch)` clears
  OVP, OCP and OT (`FLT` needs a power cycle). Guard `thermal_margin_c` on long
  full-power runs.
- `wait_operation_complete()` waits out the ~100 ms settle;
  `get_actual_sas_curve(ch)` returns the curve the mainframe realised.
- **Timed profiles:** sleep to an absolute deadline so write latency doesn't
  add up: `sleep(max(0.0, t0 + (k + 1) * STEP_S - time.monotonic()))`. A curve
  reprogram costs several round trips: on a Pi with two channels, use 5 s steps.

## 10. Avoid silent failures

- **Power up source, DUT, sink.** The rack tears down in reverse.
- **Set every instrument setting you depend on.** A front-panel current limit
  folds back the supply without an error; a load's Von, slew rates and
  protection are unknown until set.
- **Prove the stimulus by measurement:** `require_flow` after turn-on;
  `require` or `wait_until` instead of fixed sleeps.
- **Nothing happens and nothing errors?** Check upstream: supply, limit, mode,
  readbacks, then the DUT.

## Next steps

- [How a test runs](how-a-test-runs.md): run, watch and read the verdict.
- [Instrument drivers](drivers.md): the driver layer behind each plug.
- [Configuring your rig](rig-config.md): device ids and abort limits.
- [CLI reference](cli.md): `guppi run`, `--step`, `--resume-from`.

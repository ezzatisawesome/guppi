# How a test runs

A **test** is a Python file. Running it makes a **run**. Everything said during
the run goes to the **log**.

## Write

A test is an OpenHTF file under `tests/` in the rig's workspace (its files on the hub): plugs bind
hardware, measurements carry limits, and one module-level `htf.Test` ties them
together ([example](openhtf-authoring-guide.md#1-write-the-smallest-test)). A
value outside its limit fails the phase and the run. Copy the file to the bench
with `guppi put`.

## Run

Start runs from the CLI:

```
guppi run check_rail --dut SN-0042
guppi run load_step --param ch=2 --tag dvt   # read with CH = param("ch", 1)
guppi run ./my_test.py                       # a file anywhere (local rack)
```

The run is named by its test and parameters (`load_step · ch=2`) unless you
pass `--title`. It records telemetry, measurements and the log for its window
without pressing **Record**.

### The board's serial

Every run records which board it ran on. A run started without `--dut` (a
dashboard button, **Run** in the Explorer, a bare `guppi run`) takes the serial
of the rig's last run. When you swap boards, click the serial on the run pill
in the header and type or scan the new one: it applies to that run and the
runs after it. Fix a run's serial later from the Runs list (click **+ serial**,
or **Change serial** in its ⋯ menu) or with `guppi runs set ID serial=SN-0043`.
Click a serial to list that board's runs. To track a build's boards in a
doc, see [Tables](tables.md).

## Watch

While it runs, the app header shows the run's name, phase and elapsed time.
Click it to open the **Runs panel**. The panel shows each phase, each check as a
formula (`[5.21 V] > 5.15 V`), and a card for every `prompt()`. Answer a prompt
there, in the terminal, or from an agent; the first answer wins.

**Abort** stops the run. However a run ends, the rack (instrument control) puts the
bench in its safe state.

## Read the verdict

| Verdict | Exit code |
|---|---|
| PASS | `0` |
| FAIL | `1` |
| ERROR | `2` |
| ABORTED | `3` |

A run that errors after some phases or sweep points complete reads PARTIAL.
A fail names the measurement, its value and its limit. The terminal prints a
link to the run:

```
✔ PASS  (execution 69958239)
  <app>/?rig=rig-bedf7ff7&run=69958239-…&open=run
```

Anyone who can open your hub (the Guppi server) can open that link. For anyone else, use
[Share](dashboards.md#share-a-view).

Override a result with `guppi runs set ID result=pass note="…"`. The rig's own
verdict is kept beside it.

## Read the log

Each line has a source: `test`, `rack` or `instrument`. The Runs panel's
**Filter** menu chooses which to show. Instrument traffic appears only when a
device sets `log_scpi: true` in `rig_config.yml`. The log is also the
`system.log` channel in a data view.

```
guppi runs 69958239 --bundle                           # run.json, measurements.csv, run.log, scope/
guppi runs 69958239 --log --src test                   # the script's own lines
guppi query psu1.1.voltage system.log --run 69958239   # readings and log over the run
```

## Find a run later

Tests live in folders, and their runs follow them
(`guppi tests mv TEST FOLDER`). Opening a run opens its test's data view at the
run's window, with each measurement as a pin on the timeline. See
[Runs](dashboards.md#runs).

## Next steps

- [Writing tests](openhtf-authoring-guide.md): measurements, safety and sweeps.
- [CLI reference](cli.md): every `guppi run` and `guppi runs` option.

# Run a test

A **test** is a short Python file in the rig's `tests/` folder. Running it makes
a **run**: each step runs in turn, each value is checked against its limits, you
get PASS or FAIL, and the outputs turn off.

![A test run: each step runs in turn, the value is checked against its limits, and the verdict shows](images/test-run.svg)

To write one, see [Write a test](openhtf-authoring-guide.md).

## Run

Three ways, same result:

- **In the app:** in the **Folders** panel, right-click the test (or click its
  ⋯) ▸ **Run**. A test saved on the rig shows there under **Unfiled** until you
  file it, even before it has run.
- **From a terminal:**

  ```
  guppi run check_rail                        # by name
  guppi run check_rail --serial SN-0042       # with the board's serial
  guppi run load_step --param ch=2 --tag dvt  # a parameter and a tag
  ```

- **From Python:** `rig.run("check_rail", serial="SN-0042")`
  ([Control the rig with Python](python.md#5-run-a-test-and-check-the-result)).

A rig runs one test at a time. `--rig <id>` (from `guppi rigs`) picks another rig.

### The board's serial

While a test runs, the app header shows it, with the board's serial underlined:

![The run in the app header: test name, serial, time, verdict](images/header-run.png)

**Run** in the app asks for the board's serial first: scan it, type it, or
pick a recent one ([Check every board](check-every-board.md)). Click the serial
in the header to change a run's. A run without `--serial` reuses the last
run's serial. To fix an older run's: `guppi runs set ID serial=SN-0043`.

## Watch

Click the run in the header (or a run in the **Runs** panel's list) to see each
step, each value against its limits, and any question the test asks you. The
strip at the top has one bar per step; drag along it to replay the run.

![A failed check_rail run for board SN-0043 in the Runs panel: its one step in red, vout read 4.9962 V, over its limit](images/run-fail.png)

**Abort** stops the run. When a run ends, whether it passed, failed or was
stopped, Guppi turns every output off and checks it went off.
Chambers, heaters, gas flow and vacuum keep running after a pass or fail, so a
soak isn't interrupted; **Abort** turns them off too
([Stay safe](openhtf-authoring-guide.md#6-stay-safe)).

The run keeps going if your network drops.

## Read the verdict

Each measurement has limits; inside them it passes, outside it fails:

![5.01 V is inside the pass range of 4.9 to 5.1 V, so it passes; 5.21 V is outside, so it fails](images/limit-check.svg)

| Verdict | Means | Exit code |
|---|---|---|
| PASS | Every measurement in its limits | `0` |
| FAIL | A measurement out of its limits; it names the value and the limit | `1` |
| ERROR | The test crashed or couldn't start | `2` |
| ABORTED | Someone stopped it | `3` |
| PARTIAL | An error or abort after some steps finished | `2` or `3` |

The terminal prints a link to the run. Anyone who can reach your rig can open
it; for anyone else, see [What you can share](teams-and-cloud.md#what-you-can-share).

## Read the log

A run's id is in its link and in the `guppi runs` list; its first 8 characters
are enough.

```
guppi runs 69958239 --log     # its log
guppi runs 69958239 --bundle  # everything, as files
```

## Find a run later

Open the test in the **Folders** panel to see its runs; open one to see its data.

```
guppi runs --test check_rail         # every run of one test
guppi runs --status fail --since 7d  # every failure this week
guppi runs --tag dvt --serial SN-0042   # by tag and board
```

| To | Do |
|---|---|
| Tag a run | `--tag`, or its ⋯ menu ▸ **Add a tag** |
| Mark a run as passed or failed yourself | `guppi runs set ID result=pass note="why"` (the rig's verdict is kept) |
| File a test in a folder | Drag it there |
| Delete a test | `guppi rm tests/<name>.py` (its runs stay) |
| Debug one step at a time | `guppi run TEST --step` |

## Compare runs

Put each run in its own plot in a [doc](docs-pages.md#write-the-file), side by
side; or export each and compare:

```
guppi query psu1.1.voltage --run 69958239 --format csv > a.csv
guppi query psu1.1.voltage --run 7b20e611 --format csv > b.csv
```

## Next steps

- [Write a test](openhtf-authoring-guide.md): limits, safety and sweeps
- [CLI reference](cli.md#run-a-test): every `guppi run` and `guppi runs` option

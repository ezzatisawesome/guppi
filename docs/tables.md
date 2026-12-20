# Tables

A table tracks the board or unit you're testing (DUT) by serial number, or
anything else you keep a list of: fixtures, cables, rigs. It lives in a
[doc](docs-pages.md) (a page of notes and plots) and fills itself from your
test runs. To test each board and fill this table, see
[Check every board](check-every-board.md).

![A table of boards by serial with each one's result and current; SN-0041 is open, showing a defect note above its failed run](images/table-dut-history.png)

## Make one

1. Open a doc, or make one: **New** ▸ **Doc**.
2. Type `/table` and choose **Boards**.
3. Every serial that has a run shows up, with its latest result.

**Your serials are in a spreadsheet?** Copy the serial column, click the
"+ Serial" line under the table, and paste. Copy more columns and they fill the
table's columns in order.

## What a table can be about

| Choose | One row per |
|---|---|
| Boards | board or unit, by serial |
| Boards you type | serial you type in, and only those |
| Runs | run, newest first |
| Tests | test, with how its runs went |
| Rigs | rig |
| A list of your own | thing you name: a fixture, a cable |
| Plain | row you type, like any table |

Click the table's title (**Boards**, for example) to change what it's about.

## Add columns

Click **+** at the right end of the header:

- **New column…**: a column you type into (location, firmware, owner).
- **Test result**: a test's pass or fail.
- **Measurement**: a measured value, like an output current.
- **Open defects** and **Last activity**.

Click a column's header to sort, group, **Show only** one value, or hide it. A
measurement's header has **Show as bars**, which draws each value against its
limits.

## A row's history

Click the arrow beside a serial to open its history: every run and note,
newest first.

- **+ Add note** writes a **Rework**, **Defect** or **Note**, with photos.
- **Mark fixed** closes a defect.
- **Delete row** takes out a row someone typed in. A board with runs stays.

The same history opens from a run: click the serial on an open run.

## Write it by hand

A table is a `guppi` block in the doc's file:

````markdown
```guppi
show: boards
by: param:fixture
columns: count, t:tests/gate_drive.py, m:t_rise, d:location
sort: m:t_rise desc
bars: m:t_rise
```
````

| Key | Meaning |
|---|---|
| `by` | What a row is: `serial` (default), `run`, `test`, `rig`, `param:<name>` (each value of a run parameter), `detail:<name>` (each value of a typed column), `list:<name>` |
| `rows` | Only these rows, in order: `SN-0145, SN-0146`. `-` starts empty. |
| `columns` | In order: `t:<test file>`, `m:<measurement>`, `d:<typed column>`, `open` (Open defects), `last` (Last activity), `count`, `runs`; on runs also `result` |
| `sort` | `<column> asc` or `desc` |
| `group` | A column to group rows by |
| `only` | `<column>=<value>; …`, with the words **Show only** uses (`Fail`, `Out of limit`) |
| `bars` | Measurement columns drawn as bars |
| `filter` | The search the table opens with |
| `serial` | Just that row, open |

Results come from runs (`guppi run --serial SN`, `--param fixture=FX-2`); don't
type them into the doc. A run saved without a serial can get one later:
`guppi runs set ID serial=SN-0042`.

Tables of tests, rigs and typed columns count each rig's newest 20,000 runs;
a table about a run parameter, and any average of a measurement, its newest
1,000. A board's own results go back to its first run.

From the terminal, `guppi serials` lists the boards, `guppi serials show SN-0145`
shows one, and `guppi serials note SN-0145 "Swapped R12" --tag Rework` logs a
rework ([CLI](cli.md)).

# Tables and board tracking

A table in a [doc](docs-pages.md) lists boards, runs, tests or rigs from your
runs, or rows you type. Its cells are read from the runs each time, so set
each run's [board serial](how-a-test-runs.md#the-boards-serial).

## Add a table

In a doc, type `/table` and choose what it is of:

| Choice | Rows |
|---|---|
| Boards | every board, by serial |
| Boards you type | only the serials you type; recent ones pop up as you type |
| Runs | each run, newest first |
| Tests | each test: how its runs went, on how many boards |
| Rigs | each rig |
| A list of your own | rows you name (fixtures, cables), with notes |
| Plain | cells typed in the doc |

## Shape it

| To | Do |
|---|---|
| Change what it is about | Click the table's title. **Only rows typed here** keeps it to rows you add. |
| Sort, group, show only one value, hide | Click a column header. |
| Add a column | Click **+**: **New column…** (typed in place), **Test result**, **Measurement**, **Open defects**, **Last activity**. |
| See a measurement against its limits | Its header ▸ **Show as bars**. |
| Add rows | Type in the last row. Rows pasted from a spreadsheet fill the columns in order. |
| Find a row | Type in the search box. |

A cell that names a board, or a row of a list, shows an arrow that opens that row.

## A row's history

Click a row to open its history. **+ Add note** writes a **Rework**, **Defect**
or **Note** entry, with photos. **Mark fixed** closes a defect.

**Delete row** under an open row takes out one someone added: a row of a
list, or a board typed in that no run carries.

The same history opens from a run: click the serial on an open run, or the
serial on the run pill and then **History**.

## Write the block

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
| `by` | What a row is: `serial` (default), `run`, `test`, `rig`, `param:<name>` (each value of a run parameter), `detail:<name>` (each value of a board detail), `list:<name>` |
| `rows` | Only these rows, in order: `SN-0145, SN-0146`. `-` starts empty. |
| `columns` | In order: `t:<test file>`, `m:<measurement>`, `d:<detail>`, `open`, `last`, `count`, `runs`; on runs also `result` |
| `sort` | `<column> asc` or `desc` |
| `group` | A column to group rows by |
| `only` | `<column>=<value>; …`, with the words **Show only** lists (`Fail`, `Out of limit`) |
| `bars` | Measurement columns drawn as bars |
| `filter` | The search the table opens with |
| `serial` | Just that row, open |

Results come from runs (`guppi run --dut SN`, `--param fixture=FX-2`); don't
type them into the doc.

Tables of tests, rigs and details count each rig's newest 20,000 runs; a
table about a run parameter, and any average of a measurement, its newest
1,000. A board's own results go back to its first run.

## From the terminal

`guppi track` lists the boards, `guppi track show SN-0145` one board's notes
and runs, and `guppi track note SN-0145 "Swapped R12" --tag Rework` logs a
rework. See the [CLI](cli.md).

## Plain tables

**+** past the last column adds a column; **+** under the table adds a row. The
cell's menu inserts or deletes a row or column, or deletes the table. Type `/`
in a cell to link a **Run** or a **Test** with its latest result.

## Next steps

- [Docs](docs-pages.md#layout): make a table wider or put it beside a plot.
- [How a test runs](how-a-test-runs.md): serials, parameters and results.

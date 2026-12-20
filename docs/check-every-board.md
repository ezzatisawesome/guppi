# Check every board

Run the same test on each board, see PASS or FAIL, and keep every board's
latest result in one table, by serial number.

![The test setup: a barcode scanner types into the Guppi app on your laptop; the laptop reaches the rig's box over the network; the rig's box drives the power supply, psu1, which powers the board on the fixture, SN-0041, from output 1](images/setup-board-check.svg)

## 1. Press Run

Put the board on the fixture. In the **Folders** panel, right-click the test
and choose **Run**.

![The Folders panel: right-click check_rail, then Run](images/board-run-menu.png)

## 2. Type or scan the serial

A **Board serial** box opens, with the rig's recent serials under it. Scan the
new board's barcode, or type its serial and press Enter. Click a recent serial
to run on that board again. The last board's serial shows greyed in the box:
press Enter on the empty box to run on it again. **Cancel** runs nothing.

The run starts on that serial and shows in the middle of the app header.

To fix a run's serial afterwards, click the serial in the header:

![The serial box under the run in the header: SN-0041 typed in, and the run now on SN-0041](images/board-serial.png)

From a terminal: `guppi run check_rail --serial SN-0042`.

## 3. PASS or FAIL

![check_rail on SN-0042: PASSED, in green](images/board-pass.png)

![check_rail on SN-0043: FAILED, in red](images/board-fail.png)

A failed run also names the step that failed, unless the step has the test's
name, as here. The time is how long the run took; a run under a second shows
`<1 s`.

Click the run to see which value was out of its limits
([Read the verdict](how-a-test-runs.md#read-the-verdict)).

## 4. Every board in a table

Make a [doc](docs-pages.md): **Pages** ▸ **New** ▸ **Doc**.

In the doc, type `/table` and choose **Boards**. Each row is a
board, with the latest result of each test:

![A Boards table: SN-0041, SN-0042 and SN-0043, with check_rail and rail_bringup results](images/boards-table.png)

To bring in your spreadsheet, copy its column of serials, click the last row
(+ Serial) and paste: each serial becomes a row. Click a row to see that
board's runs and add notes, such as a rework.

## Add a second check

Every test you run on a board is a column of the table. This one checks the
board's current draw: it powers the board from `psu1` output 1 at 5 V and
passes when the current is between 0.1 and 0.8 A. Change the limits to your
board's, and check that 5 V is safe for it. Save it as
`~/guppi-workspace/tests/check_current.py` (the same folder as `check_rail.py`):

```python
import openhtf as htf
from openhtf.util import units

from guppi import plugs, sleep


@htf.plug(psu=plugs.PSU1)  # the instrument with id psu1
@htf.measures(htf.Measurement("current").with_units(units.AMPERE).in_range(0.1, 0.8))
def current_draw(test, psu):
    psu.set_current(1, 1.0)  # current limit first: above the 0.8 A top limit
    psu.set_voltage(1, 5.0)
    psu.set_output(1, True)
    sleep(1)  # let the board start up
    test.measurements.current = psu.measure_current(1)


test = htf.Test(current_draw)
```

Check it, then run it on the same board:

```
guppi test check ~/guppi-workspace/tests/check_current.py
guppi run check_current
```

## More

More columns, sorting and filters: [Tables](tables.md). Fix a serial on an
older run: [The board's serial](how-a-test-runs.md#the-boards-serial).

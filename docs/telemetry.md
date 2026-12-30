# Data views

A data view plots your readings over time: live as they arrive, and recorded
ones from any time before. Use it to watch a supply's current while you work,
and to look back at what happened.

## Make a data view

1. Choose **New ▸ Data view**.
2. In the **Channels** panel on the left, find `psu1.1.current` (type `current`
   in its search box to narrow the list) and click it. It plots at once.
3. Click another reading for a second plot below. To draw it on the same plot
   instead, type its name in that plot's **+ Channel or formula** box.

![Making a data view: New ▸ Data view, click psu1.1.current in Channels, then Record ▸ Start](images/data-view-setup.svg)

The view saves as you go. It's listed under **Pages** and in the **Folders**
panel.

## Watch it live

The plots share one time range, shown in their header as **Live · last 5 min**.
Click it to show the last 1 minute up to 24 hours. Scroll on a plot to zoom,
Shift+scroll to move back in time, and **Go live** to jump back to now.
**+ Time window** adds a second set of plots with its own time range, to put
last week's run beside today's.

Stretches striped and marked **Not recorded** are times nothing was saved.
Guppi shows every reading live, but keeps it only while you record or a test
runs. A live view still opens with the last 5 minutes, which the rig holds in
memory.

## Record and look back

1. Press **Record** at the top of the page, name the recording, and click
   **Start**. The button turns into a red dot and a timer.

   ![The Start recording box, named Motor spin-up](images/record-start.png)

2. Do your work. Press the red dot to stop.
3. The recording is now at the top of the **Runs** panel on the right, marked
   **Recorded**.

   ![The Runs panel: Motor spin-up, Recorded, above three check_rail test runs](images/record-in-runs.png)

4. Double-click it. Every plot moves to that stretch of time.

   ![The data view moved to the Motor spin-up recording: psu1.1.current stepping up to 0.8 A and back to 0, with Go live in its header](images/record-open.png)

A recording isn't a test run, but both are listed in the **Runs** panel. A test
run keeps its own readings; you don't need to press **Record** for it.

To open yesterday's recording, find it in the **Runs** panel (newest first, or
type its name in the search box) and double-click it. Recordings that aren't
in a folder are also listed in the **Folders** panel. No **Runs** panel?
Right-click an empty spot on the page and turn it on.

## Find a test run

Each test run shows its result (**Pass** or **Fail**) and the serial number of
the board it tested. Click a run for its steps, measured values and log.
Double-click it, or click **Open data view**, to plot its readings.

Choose what to mark on the plots under **Show on plots** in the **Channels**
panel: **Runs** and **Phases** (a test's steps) shade their time, **Results**
pin each measured value (red on a fail), **Captures** mark scope screenshots
and **Notes** show your notes. Alt+click a plot to add a note at that moment,
or Alt+drag to note a stretch of time.

## Read a zoomed-out plot

Zoomed out, the line is the average and the shaded band around it runs from
the lowest to the highest reading. A wide band means: zoom in. Zoomed in, you
see every reading. Hover a plot to copy its data as CSV or the plot as an
image.

## Share what you see

Click **Share**, then **Copy link**. Anyone with the link sees these plots over
this time, read-only, without signing in. Move to another time and share again
for a new link; × turns a link off.

While the plots are live, pick **Live** instead of **Window**: the link keeps
showing the latest readings, whether or not you're recording.

## On your phone

Open the app on your phone: `http://<hostname>.local:8000` (the rig computer's
name) on the same network, or [app.guppidev.com](https://app.guppidev.com) for
a rig linked to Guppi Cloud. It shows one page at a time. Tap the run in the
header for the **Runs** panel and to answer a test's questions.

## More

- Plot a sum or ratio: type a formula such as `eload1.1.voltage * eload1.1.current`
  in the **Channels** search box and press Enter
  ([formulas](dashboards.md#signals-and-formulas)).
- Plot one reading against another, such as an I-V curve: **+ XY** in the
  plots' header.
- Rename a reading in the legend: `"aliases": {"<rig>.psu1.1.voltage": "VIN"}`
  in the view's file.
- Open a test's runs in a chosen view: `guppi tests set TEST view=data-views/<name>.json`.
- A run's ⋯ menu tags, renames, changes the result
  (`guppi runs set ID result=pass`), edits its times (**Reset times to
  recorded** undoes that) or deletes it. Deleting a recording keeps the
  readings.
- Open a run's numbers in Excel: its ⋯ menu ▸ **Download CSV**. Readings taken within
  50 ms of each other share a row, at the first one's time.
- Start and stop recording from a [button](sequences.md): `rig.record(true)`.
- Load recorded readings into Python:
  [`rig.history`](python.md#6-save-readings-to-a-spreadsheet).
- Time zone and decimals: **Settings** (profile menu) › **Data**.

## Next steps

- [Dashboards](control.md): switch outputs and change settings
- [Upload data files](uploading-data.md): readings recorded somewhere else

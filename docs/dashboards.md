# Dashboards and data views

Both are JSON files in your rig's workspace (`guppi pull` downloads it). The folder decides the kind:

- **Dashboards** (`dashboards/*.json`) monitor and control the rig.
- **Data views** (`data-views/*.json`) show signal history with runs and
  markers on top.

## Organize pages

**Pages** lists every page: **Folders** groups them, **Recent** lists them
flat, and search covers both. **New** makes a dashboard, data view, doc, PCB
or folder.

- A folder holds pages, tests with their runs, and recordings. Drag pages in.
- A page's or folder's ⋯ (or right-click) renames, deletes, and for a folder
  sets an emoji. A double-click or F2 also renames.
- Deleting a page is immediate; **Undo** on the toast restores it. Deleting a
  top-level folder asks first, and its pages go back to Unfiled.
- Drag a page onto the open one's edge to split, or its middle to swap.
  Double-click a panel name to fill the area.
- Right-click shows or hides the Folders, Runs, Channels and Sequence logs
  panels. ⌘B shows or hides Folders.

From the terminal: [`guppi folders` and `guppi tests`](cli.md#data).

## Build a dashboard

1. Choose **New ▸ Dashboard**, then **Edit**.
2. Drag blocks from the palette. Drag to move, drag edges to resize.
3. Press ⌘S or **Done** to save.

| Keys | Action |
|---|---|
| ⌘Z, ⌘⇧Z | undo, redo |
| Shift-click | add a block or pipe to the selection |
| Shift-drag | box-select (in a P&ID, symbols fully inside) |
| ⌘C, ⌘X, ⌘V, ⌘D, Delete | act on the selection |
| ⌘A | select every block |
| R, Shift+R | rotate the selected P&ID part |

Copies paste across dashboards and tabs.

Containers arrange blocks. Leaves bind one signal with `read`, and controls
add `write`:

```json
{ "type": "panel", "title": "PSU1", "children": [
  { "type": "readout",  "read": "psu1.1.voltage", "label": "Voltage" },
  { "type": "setpoint", "read": "psu1.1.voltage_setpoint", "write": "psu1.1.set_voltage", "label": "Set V" }
]}
```

| Group | Types |
|---|---|
| Containers | `canvas` (grid, pannable), `panel` (titled; `fill` sets background), `stack`, `row`, `grid`, `tabs`, `table` (channel rows) |
| Values | `readout` (`size` sm/md/lg, `trend: true`, `variant` tile/trend/row), `bar` (`percent`, `variant` vertical/segments/ring/arc/range/cells), `waveform` |
| Digital | `indicator` (`style` dot/tile/chip/alarm/strip) |
| Controls | `toggle` (`variant` rocker/push), `button` (`write`: one click, or `variant` armed/momentary; `script` runs a [sequence](sequences.md), armed unless `variant: "instant"`), `setpoint` (`variant` stepper/slider/fader/dial), `select` (`variant: "segmented"`) |
| Media | `media` (camera, latest capture or URL), `xy_plot` |
| Other | `label` (`variant: "note"` for markdown), `trace`, `matrix`, `orientation`, `text_input` |

Leaves style themselves from the signal. `readout` and `bar` turn amber
outside `warnMin`/`warnMax` and red outside `limitMin`/`limitMax`. Name and
colour graph lines with `traces`; a second unit gets its own axis:

```json
"traces": {"daq1.ai0": {"name": "TC 1", "color": "#12B5D4"}}
```

### Signals and formulas

A signal is a dot-path: `dmm1.voltage`, or `eload1.1.current` (device,
channel, signal). [Scripts on the rig](scripts.md) are devices too. Any path
can be a formula:

```
eload1.1.voltage * eload1.1.current        # power, in W
(daq1.3.voltage - 1.25) / 0.005 [°C]       # set the unit in brackets
pt1.pressure > 300                         # 1 or 0, for alarms
```

Formulas support `+ - * / % ^`, comparisons, `sqrt`, `abs`, `min`, `max`,
`log`, trig, `pi` and `e`. Legends suggest signal names; `guppi catalog` lists them all.

### Design rules

`guppi push --check` enforces these, naming the block (`--no-lint` skips):

- every graph in a panel whose title names it; at least one graph per page
- no empty containers or grid rows
- a readout beside its graph, in the same colour
- one colour per signal, at most eight colours, at most two readout sizes
- no static text that looks like a reading

Copy from `docs/public/examples/dashboards/reference.json`, its sibling
templates, and the per-instrument panels in `patterns/`. The
`guppi-dashboard-design` skill has the full rules.

## Draw a P&ID or one-line diagram

Put parts and `connector`s in a `canvas` inside a `panel`. Leave out
positions; the board lays it out.

```json
{ "id": "dc", "type": "panel", "title": "DC bus", "col": 0, "row": 0, "colSpan": 12, "rowSpan": 6,
  "children": [{ "id": "dc-canvas", "type": "canvas", "children": [
    { "id": "psu", "type": "psu", "label": "BATT", "read": "psu1.1.output", "write": "psu1.1.set_output" },
    { "id": "bus", "type": "header", "label": "DC BUS 28 V", "read": "bus.voltage", "live": "bus.voltage > 24" },
    { "id": "htr", "type": "equipment", "tag": "HTR", "shape": "box", "label": "Heater", "read": "heater.current" },
    { "id": "w0", "type": "connector", "from": "psu:+", "to": "bus" },
    { "id": "w1", "type": "connector", "from": "bus", "to": "htr" }
  ]}]}
```

| Group | Parts |
|---|---|
| Fluids | `tank`, `pump`, `vacuum_pump`, `filter`, `mfc`, `heat_exchanger`, `valve`, `ball_valve`, `needle_valve`, `solenoid_valve`, `check_valve`, `relief_valve`, `valve_3way`, `regulator`, `orifice`, `quick_disconnect` |
| Electrical | `switch`, `relay`, `breaker`, `fuse`, `psu`, `eload`, `battery`, `pv_array`, `dcdc`, `meter`, `motor`, `ground` |
| Gauges | `instrument` (wire its `tap`), `inline_instrument` |
| Any | `equipment` (`shape: "box"` with a `tag`), `header` (bus or fluid header) |

Green is live, dim is dead, amber is caution, red is alarm, plain is unknown.
Power flows from sources that read on, and flow from running pumps. Both pass
closed breakers and open valves, and stop at loads.

| Option | Effect |
|---|---|
| `role` | `source`, `through` or `load` |
| `live` | a condition that decides the part on its own |
| `warnMin`, `limitMin`, … | amber near the rig's abort limit, red past it |
| `alarm`, `caution` | a fault bit or condition |
| `write` | click to switch; a level opens a value box |
| `variant: "guarded"` | needs a second click |
| `colorRules` | `[{"when": "pt1.pressure > 400", "color": "#ef4444"}]`, first match wins |

In the editor, click parts in order to wire a chain. Preview the drawing:

```
guppi preview board.json --png
```

The preview and `guppi push --check` fail on overlaps, a line through a part,
a drawing wider than its panel, or a missing part or terminal. Terminal names
are in the `guppi-pages` skill. See
`docs/public/examples/dashboards/template-pid.json`.

## Record and pause

- **Record** saves telemetry to history and survives the rig going offline. A
  sequence calls `rig.telemetry(true)`.
- Press `P` to pause the display. Data and recording continue.

## Build a data view

Choose **New ▸ Data view**, then click signals in the **Channels** panel to
plot them in the selected lane. A data view is a stack of lanes, each a strip
of time:

| Block | Shows |
|---|---|
| `panel` | timeline plot of numeric, on/off, text and log channels |
| `xy` | one channel against others (I-V curves), with Y1/Y2 and swap |
| `trace`, `image` | a capture |

Lanes pan and zoom alone or linked. **Go live** returns a lane to now.
Scroll to zoom, Shift+scroll to move in time. Hover a plot to copy its data as
CSV or the graph as an image. Rename legend channels with `"aliases"`:
`{"<rig>.psu1.1.voltage": "VIN"}`.
**Settings** sets the time zone, decimal places, and auto-save (on by default).

### Rig events

Turn events on from the **rig** tiles in the Channels panel (the file's
`"events"` list). Runs, phases and results are on by default.

| Event | Shows |
|---|---|
| Runs, phases | spans tinted by verdict; phases as dashed lines |
| Results | measurement pins, red on fail; [`.stream()`](openhtf-authoring-guide.md) a measurement to plot it |
| Captures | ◆ at the trigger. Click to open; Shift+click for Δ markers or to overlay another ◆ |
| Notes | Alt+click a marker, Alt+drag a region, or `guppi note` |
| Recordings, connection | recording spans, offline spans, disconnects |

Add `psu1.log` or `system.log` to a panel to list log lines on the time axis.

### Runs

The **Runs** panel lists runs and recordings, newest first; in a folder, only
that folder's.

- Filter and group from the column headers.
- Click a run for its steps, verdict and log. Double-click to move every lane
  to it.
- Set a test's data view from its row, right-click › Open in…, or
  `guppi tests set TEST view=data-views/<name>.json`.
- The ⋯ menu tags, renames, sets the result (`guppi runs set ID result=pass`),
  edits times (**Reset times to recorded** undoes) or deletes for good.

### Share a view

Click **Share**, then **Copy link**. Anyone with it sees this layout and time
windows, read-only, without sign-in; XY plots, traces, images and logs are
left out. × turns a link off. Pan elsewhere and share again for a new link.

### Read a zoomed-out chart

The line is the bucket mean. The shaded band is the exact min–max, so a wide
band means zoom in. Zoomed in, and at the live edge, you see raw samples. For
numbers that matter, export with `guppi runs <id> --bundle` or query
[the database](data-access.md).

## Build pages as code

Run `guppi skills install` once, then ask a coding agent, for example, "draw
the coolant loop as a P&ID". It works with `guppi catalog`, `guppi preview`
and `guppi push --check` ([pages as files](cli.md#dashboards-and-data-views-as-files)).
Open pages reload within seconds of a push.

## Next steps

- [Docs](docs-pages.md): reports with live plots.
- [Buttons and sequences](sequences.md): scripted buttons.

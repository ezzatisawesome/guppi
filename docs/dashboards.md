# Dashboard blocks

A dashboard is built from blocks: a number, a graph, a light, a switch, a
button. This page lists every block, what it does and the options it takes,
then the editor's keys, formulas and the file format. Reach for it when you
want a block you haven't used, or you're writing a dashboard as a file. To
make your first dashboard, see [Dashboards](control.md).

## Add a block

Open a dashboard and click **Edit**. There are two ways to add a block.

**Drag a reading.** The **Channels** list shows every reading on the rig.
Drag one onto the page and Guppi picks the block for it:

| You drag | You get |
|---|---|
| An on/off setting you can change (an output, a relay) | a switch (`toggle`) |
| A read-only on/off (a fault flag) | a light (`indicator`) |
| A number you can set (a voltage setpoint) | a box to type it in (`setpoint`) |
| A plain number | its value (`readout`) |
| A number with a known range (a percent, a temperature) | a bar or gauge (`bar`) |

Commands aren't in the **Channels** list. Some come with an instrument's
ready-made panel (a scope's Run, Stop and Single). For any other, add a
**Script button** that runs `await rig.send("myboard.reset", {});`, or add a
`button` in the file ([Press a button](#press-a-button)).

**Add from the Blocks tab.** These blocks need no reading to start with:

| Group | Blocks |
|---|---|
| **Layout and text** | Panel, Row, Column, Tabs, Table, XY plot, Label, Note, Script button, Media |
| **More** | Scope trace, Test matrix, Orientation, Text input |
| **P&ID** | a P&ID panel, then tanks, pumps, valves and other piping parts |
| **Electrical** | bus, switch, relay, breaker, fuse, supply, battery and other one-line parts |

Click a block to change its label, its reading and its style. To show the
same reading another way (a number as a gauge, a switch as a light), pick a
new form from the block's **Show as** chip.

In a dashboard file each block is a JSON object with a `type`: the name in
code font in the tables below. [The file format](#the-file-format) explains
the rest.

## Show a number

| Block | Looks like | Options |
|---|---|---|
| `readout` | the value and its unit | `variant`: plain (default), `medium` or `large` (a bigger number), `trend` (a big number with a small graph of its recent history), `tile`, `row` (one quantity on several channels, side by side). |
| `bar` | a bar or gauge filled to the value | `variant`: horizontal bar (default), `vertical`, `segments`, `ring`, `arc`, `range` (the value against its setpoint), `cells` (each cell of a battery pack). `percent: true` shows a percent instead of the value. |

Segments, ring and arc draw against a range: the block's **Min** and **Max**,
else the instrument's range, else 0–100 for a percent.

Both blocks turn amber outside a warning limit (`warnMin`, `warnMax`) and red
outside a fail limit (`limitMin`, `limitMax`):

```json
{ "type": "readout", "read": "pt1.pressure", "label": "Tank", "variant": "tile",
  "warnMax": 250, "limitMax": 300 }
```

## Show a graph

| Block | Shows | Options |
|---|---|---|
| `plot` | readings over time, one line each | `read`, plus `reads` for more lines. `window`: seconds of history shown (default 10). |
| `xy_plot` | one reading against another, such as current against voltage for an I-V curve | `series`: each line's X and Y signal |
| `trace` | a scope's captured waveform; it follows each new capture | `read`: the capture, such as `scope1.capture_waveform` |

Name and colour each line with `traces`. A line in a second unit (amps beside
volts) gets its own axis:

```json
"traces": {"daq1.ai0": {"name": "TC 1", "color": "#12B5D4"}}
```

## Show on or off

`indicator` is a light that shows whether its signal is on. Pick its look with
`style`: `dot` (lights, the default), `tile`, `chip`, `alarm` (one tile that
says whether any fault has tripped) or `strip` (a row of many).

```json
{ "type": "indicator", "read": "psu1.1.output", "label": "Output", "style": "tile" }
```

## Switch something on or off

`toggle` is a switch for an output, a relay or a valve. `variant` sets how
you flip it:

- switch (the default): one click.
- `rocker`: two buttons, one for on and one for off.
- `guarded`: lift a cover, then switch.
- `chip`: a small button with its label on it, filled while on.

`read` is the on/off state and `write` is the command that sets it:

```json
{ "type": "toggle", "read": "psu1.1.output", "write": "psu1.1.set_output",
  "label": "Output", "variant": "guarded" }
```

## Set a value

| Block | Does | Options |
|---|---|---|
| `setpoint` | sets a number, such as a supply's voltage | `variant`: `input` (type it, the default), `stepper` (− and + buttons), `slider`, `fader`, `dial`. `step`: how far one press of − or + (or one turn of the dial) moves it. |
| `select` | picks one of a setting's choices, such as a mode | a dropdown by default; `variant: "segmented"` shows the choices as buttons |
| `text_input` | sends text you type | `write`: the command it sends to |

A setpoint's `read` is the setpoint (`psu1.1.voltage_setpoint`), not the
measured `psu1.1.voltage`
([Readings and settings](control.md#readings-and-settings)):

```json
{ "type": "setpoint", "read": "psu1.1.voltage_setpoint", "write": "psu1.1.set_voltage",
  "label": "Set V", "variant": "stepper", "step": 0.1 }
```

## Press a button

`button` does one of two things:

- With `write`, it sends one command per click. A command that can turn an
  output on, or that resets, recalls or calibrates, asks you to confirm
  first.
- With `script`, it runs a [sequence](sequences.md): a short script of steps.
  It asks you to confirm unless `variant` is `"instant"`. This is the
  **Script button** in **Layout and text**.

For a `write` button, `variant` changes how it's pressed:

- `armed`: press, then press again within 3 s.
- `momentary`: on only while you hold it. Not offered for a command that
  turns an output on.

```json
{ "type": "button", "label": "Run", "write": "scope1.run" }
```

## Show a picture, text or results

| Block | Shows |
|---|---|
| `media` | a camera's live view, an instrument's latest capture, or an image or video from a web address |
| `label` | a line of text. `variant: "note"` makes it a note written in markdown. |
| `matrix` | test results |
| `orientation` | which way something points, from roll, pitch and yaw signals |

## Arrange blocks

Containers hold other blocks in `children`:

| Block | Arranges |
|---|---|
| `canvas` | blocks on a grid you can pan: the page itself, or the drawing in a P&ID panel |
| `panel` | blocks in a box with a title. `fill` sets its background colour. |
| `row` | blocks side by side; `variant`: `pair` (a reading and its control on one line) or `chips` (many small on/off buttons under one label) |
| `stack` | blocks one above the other (Column in the app) |
| `grid` | blocks in 2, 3 or 4 columns |
| `tabs` | panels as tabs, one shown at a time |
| `table` | readings as the rows of a table |

```json
{ "type": "panel", "title": "PSU1", "children": [
  { "type": "readout",  "read": "psu1.1.voltage", "label": "Voltage" },
  { "type": "setpoint", "read": "psu1.1.voltage_setpoint", "write": "psu1.1.set_voltage", "label": "Set V" },
  { "type": "toggle",   "read": "psu1.1.output", "write": "psu1.1.set_output", "label": "Output" }
]}
```

## Draw a P&ID

A P&ID (piping and instrumentation diagram) is a drawing of your system:
tanks, pumps, valves, relays and the pipes and wires between them, each part
showing its live state. Add a P&ID panel from the **P&ID** group, then drop
parts into it. How to draw and wire one:
[Piping and electrical diagrams](pid.md).

## Keys in the editor

| Keys | Does |
|---|---|
| ⌘Z, ⌘⇧Z | undo, redo |
| Shift-click | add a block or pipe to the selection |
| Shift-drag | select everything in a box (in a P&ID, the parts fully inside it) |
| ⌘C, ⌘X, ⌘V, ⌘D, Delete | copy, cut, paste, duplicate or delete the selection |
| ⌘A | select every block |
| R, Shift+R | rotate the selected P&ID part |

You can paste a copied block into another dashboard or tab.

## Signals and formulas

A [signal](concepts.md) is one reading or setting, named by a dot-path:
`dmm1.voltage`, or `eload1.1.current` (device, channel, signal). Programs
added as instruments ([how](scripts.md)) work the same way.

Anywhere a block takes a signal, you can write a formula instead:

```text
eload1.1.voltage * eload1.1.current        # power, in W
(daq1.3.voltage - 1.25) / 0.005 [°C]       # set the unit in brackets
pt1.pressure > 300                         # 1 or 0, for alarms
```

Formulas support `+ - * / % ^`, comparisons, `sqrt`, `abs`, `min`, `max`,
`log`, trig, `pi` and `e`.

- Legends suggest signal names. `guppi catalog` lists them all.
- In a data view, type a formula into the **Channels** search and press
  Enter to plot it.
- With several rigs, add the rig's name or id: `psu1.1.voltage@Condor` is
  that rig's signal.

## The file format

A dashboard file is JSON. Each block has a `type` and the options above.

- `read` is the signal a block shows.
- `write` is the command a control calls when you use it.
- `children` holds the blocks inside a container.

A block styles itself from its signal, so most need only `type`, `read` and
`label`. Whole dashboards to copy:
[reference.json](https://github.com/ezzatisawesome/guppi/tree/main/docs/public/examples/dashboards/reference.json),
the templates beside it, and the per-instrument panels in
[patterns/](https://github.com/ezzatisawesome/guppi/tree/main/docs/public/examples/dashboards/patterns).

## Design rules

`guppi push --check` rejects a dashboard file that breaks these, and names
the block (`--no-lint` skips the check). The app doesn't check, so follow
them by hand there:

- Put every graph in a panel whose title names it, and at least one graph on
  each page.
- No empty containers or grid rows.
- Put a readout beside its graph, in the same colour.
- One colour per signal, at most eight colours, at most two readout sizes.
- No fixed text that looks like a reading.

The `guppi-dashboard-design` skill has the full rules.

## Build one with an AI agent or as a file

Run `guppi skills install` once, then ask a coding agent, for example, "draw
the coolant loop as a P&ID". It works with `guppi catalog`, `guppi preview`
and `guppi push --check` ([pages as files](cli.md#edit-pages-as-files)).
Open pages reload within seconds of a push. claude.ai and ChatGPT can build
dashboards and docs too, through the [connector](cli.md#connect-an-ai-app).

## Next steps

- [Dashboards](control.md): make one in the app
- [Piping and electrical diagrams](pid.md): draw your system
- [Buttons and sequences](sequences.md): script a button

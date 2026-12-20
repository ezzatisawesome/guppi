# Piping and electrical diagrams

A dashboard can be a drawing of your system, piping (P&ID) or electrical
(one-line, power distribution), where every part shows its live state and
clicking a part switches it.

## Draw one in the app

1. Open a dashboard, click **Edit**, and in **Blocks**, under **P&ID**, add a
   **P&ID panel**.
2. Drop parts into it: tanks, pumps and valves under **P&ID**; relays,
   breakers, supplies and loads under **Electrical**.
3. Click a part, and in the toolbar above it set its **Signal**: the reading it
   shows. A relay or valve whose signal can be switched also switches when
   clicked.
4. Choose **Connect**, then click one part and the next to draw a wire or pipe
   between them. Press **Done**.

The examples below are the same drawings written as files.

## Example: a battery test stand

A supply and a battery pack feed a DC bus through relays K1 and K2; K3 connects
an electronic load. Green is powered. K2 is open, so the pack is cut off from
the bus. In the app, click K2 to close it.

![A one-line diagram: PSU and pack feed the DC bus through K1 and K2, the load hangs off K3; K2 is open](images/diagram-electrical.png)

```json
{ "id": "power", "type": "panel", "title": "Battery test stand", "col": 0, "row": 0, "colSpan": 12, "rowSpan": 7,
  "children": [{ "id": "power-canvas", "type": "canvas", "children": [
    { "id": "psu",  "type": "psu",     "label": "PSU",    "read": "psu1.1.output",     "write": "psu1.1.set_output" },
    { "id": "k1",   "type": "breaker", "label": "K1",     "read": "daq1.relay1",       "write": "daq1.set_relay1" },
    { "id": "bus",  "type": "header",  "label": "DC BUS", "read": "psu1.1.voltage" },
    { "id": "k2",   "type": "breaker", "label": "K2",     "read": "daq1.relay2",       "write": "daq1.set_relay2" },
    { "id": "k3",   "type": "breaker", "label": "K3",     "read": "daq1.relay3",       "write": "daq1.set_relay3" },
    { "id": "pack", "type": "battery", "label": "PACK",   "read": "bms1.pack_voltage" },
    { "id": "load", "type": "eload",   "label": "LOAD",   "read": "eload1.1.output",   "write": "eload1.1.set_output" },
    { "id": "w1", "type": "connector", "from": "psu", "to": "k1" },
    { "id": "w2", "type": "connector", "from": "k1",  "to": "bus" },
    { "id": "w3", "type": "connector", "from": "bus", "to": "k2" },
    { "id": "w4", "type": "connector", "from": "bus", "to": "k3" },
    { "id": "w5", "type": "connector", "from": "k2",  "to": "pack" },
    { "id": "w6", "type": "connector", "from": "k3",  "to": "load" }
  ]}]}
```

Each part names what it shows (`read`) and what a click does (`write`); each
`connector` is a wire. Leave out positions: the drawing lays itself out.
[Whole file](https://github.com/ezzatisawesome/guppi/tree/main/docs/public/examples/dashboards/example-battery-stand.json).

## Example: a coolant loop

A pump draws from tank T-1 into a supply header; valves XV-1 and XV-2 feed two
cold plates. The pump is on and XV-1 is open, so flow (green) reaches cold
plate A; XV-2 is shut. In the app, click a valve to open or shut it.

![A P&ID: tank, pump, supply header, two valves to two cold plates; flow reaches cold plate A only](images/diagram-piping.png)

Same idea, with `tank`, `pump`, `valve` and `equipment` parts:
[whole file](https://github.com/ezzatisawesome/guppi/tree/main/docs/public/examples/dashboards/example-coolant-loop.json). A larger drawing with both kinds:
[template-pid.json](https://github.com/ezzatisawesome/guppi/tree/main/docs/public/examples/dashboards/template-pid.json).

## Parts

| Group | Parts |
|---|---|
| Fluids | `tank`, `pump`, `vacuum_pump`, `filter`, `mfc`, `heat_exchanger`, `valve`, `ball_valve`, `needle_valve`, `solenoid_valve`, `check_valve`, `relief_valve`, `valve_3way`, `regulator`, `orifice`, `quick_disconnect` |
| Electrical | `switch`, `relay`, `breaker`, `fuse`, `psu`, `eload`, `battery`, `pv_array`, `dcdc`, `meter`, `motor`, `ground` |
| Gauges | `instrument` (wire its `tap`), `inline_instrument` |
| Any | `equipment` (`shape: "box"` with a `tag`), `header` (bus or fluid header) |

## Colours and options

Green is powered or flowing, dim is off, amber is caution, red is alarm, plain
is unknown.
Wires turn green from every power source that reads on (a supply, a battery, or
`role: "source"`); pipes from every running pump or flow source. Green passes
closed breakers, open valves and parts with no reading, and stops at loads and
at parts that read off.

| Option | Effect |
|---|---|
| `role` | `source`, `through` or `load` |
| `live` | a condition that decides the part on its own |
| `warnMin`/`warnMax`, `limitMin`/`limitMax` | amber outside the warn bounds, red outside the limits, as on readouts. A part also turns amber within 10 % of the rig's abort limit on its signal and red past it. |
| `alarm`, `caution` | a fault bit or condition |
| `write` | click to switch; a level opens a value box |
| `variant: "guarded"` | needs a second click |
| `colorRules` | `[{"when": "pt1.pressure > 400", "color": "#ef4444"}]`, first match wins |

## Draw and check

In the editor, click parts in order to wire a chain. Preview the drawing:

```
guppi preview board.json --png
```

The preview and `guppi push --check` fail on overlaps, a line through a part,
a drawing wider than its panel, or a missing part or terminal. A line can name
the terminal it lands on (`"from": "psu:-"`); left out, the drawing picks the
one facing the line, and `--check` lists the terminals a part has.

## Next steps

- [Dashboards](control.md)

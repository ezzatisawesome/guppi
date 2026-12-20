# Dashboards

A dashboard is your control panel: a page of live readings, switches and
settings for your supplies, loads, relays and valves. Every switch and number
on it shows what the instrument reports, so you see at once whether a change
took.

![A dashboard: the supply's live current plot, its current and voltage, an Output switch, Set voltage, and a Motor power switch beside the battery temperature](images/dashboard-bench.png)

## Make a dashboard

1. Choose **New ▸ Dashboard**. The empty page lists your instruments: click
   one, such as your supply, to get its ready-made panel.
2. To add more, click **Edit**. The **Channels** list on the left shows every
   reading with its live value. Drag one onto the page, and Guppi picks a block
   that fits it: drag `voltage setpoint` for a box to set the voltage (with the
   measured voltage beside it), or `output` for an on/off switch.
3. Drag blocks to move them, and their edges to resize. Click a block to
   change its label or its style.
4. Click **Done**. Changes save as you go.

![Making a dashboard: New ▸ Dashboard, Edit, drag voltage setpoint and output onto it, Done, switch the output on and press + twice](images/dashboard-setup.svg)

The three blocks you'll use most:

| Block | Does | For example |
|---|---|---|
| **Readout** | shows a value | the supply's current |
| **Setpoint** | sets a value: type a number and press Enter, or pick the **Stepper** style for − and + buttons | the supply's voltage |
| **Toggle** | switches something on or off | an output, a relay |

For every block, and to build a dashboard as a file:
[Dashboard blocks](dashboards.md).

## Readings and settings

A supply has two voltages, and Guppi names both:

| Name | What it is |
|---|---|
| `psu1.1.voltage` | What the supply measures at output 1 right now. A reading: you can't set it. |
| `psu1.1.voltage_setpoint` | The voltage you asked for, as the supply reports it back. |
| `psu1.1.set_voltage` | The command that changes the setpoint. |

A **Setpoint** block's **Channel** is the setpoint, `psu1.1.voltage_setpoint`;
Guppi fills in the command, `psu1.1.set_voltage`, for you. A **Readout** of
`psu1.1.voltage` beside it shows what actually came out.

![A Setpoint block selected while editing: its Channel is psu1.1.voltage_setpoint](images/dashboard-setpoint-channel.png)

## Without a dashboard: the Devices page

Click the rig's name at the top of the page, then **Devices**, then an
instrument. Each output has an **On**/**Off** button that switches it. Click a
setting, such as **Voltage setpoint**, type the new value and click **Set**.
**Find any setting** searches all of them.

![psu1 on the Devices page: CH1 On, its voltage and current, and Voltage setpoint open with a Set button](images/devices-setpoint.png)

## Every way to set a value

Five volts on `psu1` output 1, then the output on:

| From | Set 5 V | Output on |
|---|---|---|
| The app | Devices page or a dashboard **Setpoint** | **On** button, or a dashboard **Toggle** |
| [Python](python.md#3-change-a-setting) | `rig.set("psu1.1.voltage", 5.0)` | `rig.set("psu1.1.output", True)` |
| [The command line](cli.md) | `guppi set psu1.1.voltage 5` | `guppi set psu1.1.output on` |
| [A test](openhtf-authoring-guide.md) | `psu.set_voltage(1, 5.0)` | `psu.set_output(1, True)` |
| [A button's sequence](sequences.md) | `rig.send("psu1.1.set_voltage", { value: 5 })` | `rig.send("psu1.1.set_output", { enabled: true })` |
| [A dashboard file](dashboards.md) | `"read": "psu1.1.voltage_setpoint", "write": "psu1.1.set_voltage"` | `"read": "psu1.1.output", "write": "psu1.1.set_output"` |

`rig.set` and `guppi set` accept the reading's name (`psu1.1.voltage`) and set
its setpoint. Both return the value the instrument reports back.

## Take control

When two people work on one rig, one of them can take control so that only
their clicks go through. Click the rig's name at the top of the page, then
**Take** (or **Take over** from whoever has it). Everyone else's controls are
greyed out until you click **Release**. Scripts and tests aren't stopped by
it: agree who drives the bench.

## Stay safe

Give the rig limits on any reading, such as a battery voltage or a chamber
pressure. When one is crossed, Guppi turns every output off and stops the test:
[safety limits](rig-config.md#safety-abort-limits--safety).

## More

- Draw the dashboard as your system, with relays, breakers, pumps and valves
  that switch when clicked: [Piping and electrical diagrams](pid.md).
- One button that sets, waits, checks and asks the operator:
  [Buttons and sequences](sequences.md).
- Control the rig from Python on your laptop:
  [Python](python.md#3-change-a-setting).

## Next steps

- [Write a test](openhtf-authoring-guide.md): the same steps, with pass/fail and a record

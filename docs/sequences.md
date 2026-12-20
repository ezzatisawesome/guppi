# Buttons and sequences

A script button runs a short procedure from a dashboard: a power-on ramp, a
sweep, a protection check. You write its steps in JavaScript. Each press is
kept as a run with a result, but it has no measured limits: for pass/fail
against limits, write a [test](openhtf-authoring-guide.md) instead.

![Press a button and its steps run in order: current limit, output on, ramp, output off, done](images/sequence-button.svg)

A button drives devices the rig already has, through `rig`; it can't open a
port itself. (A `button` without a `script` fires one command; `variant:
"momentary"` sends `true` on press and `false` on release.)

## Write a sequence

Open the dashboard, click **Edit** (top right), drag a **Script button** from the
palette onto it, and open its script editor. The
script is an async JavaScript function body with `rig` in scope:

```js
await rig.record(true);                                 // start recording
await rig.send("psu1.1.set_current", { value: 5 });     // current limit first
await rig.send("psu1.1.set_voltage", { value: 32 });
await rig.send("psu1.1.set_output", { enabled: true });
await rig.sleep(500);
await rig.send("eload1.1.set_output", { enabled: true });
await rig.note("DUT enabled");
await rig.record(false);
rig.log("powered on");
```

Command paths and their arguments (`value`, `enabled`) are listed by
`guppi catalog psu1 --all`. `rig.send("psu1.1.set_voltage", { value: 32 })` is
the same change as Python's `rig.set("psu1.1.voltage", 32)`
([every way](control.md#every-way-to-set-a-value)). Each `send` resolves after the rig acts, so steps
run in order. A syntax error
disables the button. Each press is recorded in the Runs panel and ends PASS
(the script finished), FAIL (`rig.fail`), ERROR (a command failed or the script
threw) or ABORTED (**Stop**).

## The `rig` API

| Call | What it does |
|---|---|
| `await rig.send(path, params)` | Run one command. Setters take `{value}`, enables `{enabled}`, others `{}`. |
| `await rig.read(path)` | Read a signal's current value. |
| `await rig.sleep(ms)` | Wait in milliseconds. Stop interrupts it. |
| `rig.log(msg, level?)` | Write a log line (`"debug"`, `"info"`, `"warn"`, `"error"`). Synchronous. |
| `rig.fail(reason)` | End the run as FAIL. |
| `await rig.prompt(msg \| spec)` | Ask the operator. `null` means cancelled. |
| `await rig.record(true \| false, label?)` | Start or stop a recording. `true` asks for a label first, unless you give one. |
| `await rig.note(msg)` | Add a note to the timeline. |
| `await rig.press(label)` | Press another button on this dashboard and wait for it to finish. |

To use a value in the script, read it:

```js
const vpp = await rig.read("scope1.1.vpp");   // tick vpp in the scope's Readings grid first
if (vpp > 0.2) rig.fail(`ripple too high: ${vpp} V`);
```

A command's own answer, if it has one, is in `.result` of what `rig.send`
returns.

Nothing checks paths in a script, not even `guppi push --check`. Copy each
from the signal picker or `guppi catalog`.

There is no `waitFor`. Loop `read` and `sleep` a bounded number of times, then
`rig.fail` if the state never arrives. Check a result the same way:

```js
await rig.send("load3.1.set_current", { value: 4.2 });   // above the 3.5 A eFuse
await rig.sleep(500);
if (await rig.read("dut1.efuse_tripped") !== 1) rig.fail("eFuse did not trip");
```

## Ask the operator

```js
const amps = await rig.prompt({ type: "number", message: "Load current (A)",
                                min: 0, max: 5, step: 0.1, default: 1 });
const go   = await rig.prompt({ type: "boolean", message: "Proceed with ramp?" });
const rng  = await rig.prompt({ type: "select", message: "Range",
                                options: ["0–2 A", "2–5 A"] });
if (amps === null) return;
```

A bare string asks for text.

## Combine buttons

```js
await rig.press("Power On");
await rig.sleep(2000);
await rig.press("Load Ramp");
```

`rig.press` matches a label or node id; the first match wins. All calls share one
Stop, and their log lines carry the button's label. Calling a button already
running in the chain throws.

One button runs at a time per browser; inside it, `Promise.all` can run two
different buttons at once. A button stays disabled, with the
reason shown, while another sequence runs, another client holds control, or
the board is in edit mode.

## Handle failures and Stop

A failed `send` ends the run. Catch it to clean up:

```js
try {
  await rig.send("load1.1.set_current", { value: 10 });
} catch (err) {
  await rig.send("load1.1.set_output", { enabled: false });
}
```

**Stop** ends the run at once, and every later `rig` command throws, even in
`catch` and `finally`, so cleanup can't de-energize: a supply a stopped ramp
turned on stays on until you turn it off on the dashboard. Set the source's
current limit before energizing, and give the rig
[abort limits](rig-config.md#safety-abort-limits--safety): they trip and turn
the outputs off whatever is driving them.

## Set button options

| Option | What it does |
|---|---|
| `label` | Button text, and the name `rig.press` matches. |
| `variant` | Default: press to arm, press again within 3 s to run. `"instant"` runs on one click. `"momentary"` (no script) sends `true` on press and `false` on release. |
| `hotkey` | A bare key (`"space"`, `"s"`, `"f2"`). A press works like a click, including the second press to run. Not `"p"`, `"!"` or Enter, Esc, Tab, Backspace, arrows. |

Scripts run in a sandbox with only `rig`: no network, DOM, storage or files.

## Next steps

- [Write a test](openhtf-authoring-guide.md): procedures with limits and a verdict.
- [Dashboards](control.md): build the board the buttons live on.

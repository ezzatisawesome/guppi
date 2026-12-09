# Buttons and sequences

A script button runs a short procedure from a dashboard: a power-on ramp, a
sweep, a protection check. For repeatable pass/fail tests with limits, write an
[OpenHTF test](openhtf-authoring-guide.md) instead. (A `button` without a
`script` fires one command; `variant: "momentary"` sends `true` on press and
`false` on release.)

## Write a sequence

In dashboard edit mode, add a **Script button** and open its script editor. The
script is an async JavaScript function body with `rig` in scope:

```js
await rig.telemetry(true);                              // start recording
await rig.send("psu1.1.set_voltage", { value: 32 });
await rig.send("psu1.1.set_current", { value: 5 });
await rig.send("psu1.1.set_output", { enabled: true });
await rig.sleep(500);
await rig.send("eload1.1.set_output", { enabled: true });
await rig.annotate("DUT enabled");
await rig.telemetry(false);
rig.log("powered on");
```

Each `send` resolves after the rig acts, so steps run in order. A syntax error
disables the button. Each press is recorded in the Runs panel and ends PASS,
FAIL, ERROR or ABORTED.

## The `rig` API

| Call | What it does |
|---|---|
| `await rig.send(path, params)` | Run one command. Setters take `{value}`, enables `{enabled}`, others `{}`. |
| `await rig.read(path)` | Read a signal's current value. |
| `await rig.sleep(ms)` | Wait in milliseconds. Stop interrupts it. |
| `rig.log(msg, level?)` | Write a log line (`"debug"`, `"info"`, `"warn"`, `"error"`). Synchronous. |
| `rig.fail(reason)` | End the run as FAIL. |
| `await rig.prompt(msg \| spec)` | Ask the operator. `null` means cancelled. |
| `await rig.telemetry(true \| false)` | Start or stop recording. `true` asks for a label first. |
| `await rig.annotate(msg)` | Add a note to the timeline. |
| `await rig.run(label)` | Run another button on this board inline. |

A command that returns data puts it in `.result`:

```js
const r = await rig.send("scope1.measure", { measurement: "vpp", channel: 1 });
rig.log(`ch1: ${r.result.value} ${r.result.unit}`);   // value is null if unmeasurable
```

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
await rig.run("Power On");
await rig.sleep(2000);
await rig.run("Load Ramp");
```

`rig.run` matches a label or node id; the first match wins. All calls share one
Stop, and their log lines carry the button's label. Calling a button already
running in the chain throws. `Promise.all` runs two different buttons at once.

One sequence runs at a time across this browser's tabs. A button stays disabled, with the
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
`catch` and `finally`, so cleanup can't de-energize. Rely on instrument limits
and the rack watchdog; set the source current limit before energizing.

## Set button options

| Option | What it does |
|---|---|
| `label` | Button text, and the name `rig.run` matches. |
| `variant` | Default: press to arm, press again within 3 s to run. `"instant"` runs on one click. |
| `hotkey` | A bare key (`"space"`, `"s"`, `"f2"`). Follows arm and confirm. Not `"p"`, `"!"` or Enter, Esc, Tab, Backspace, arrows. |

Scripts run in a sandbox with only `rig`: no network, DOM, storage or files.

## Next steps

- [Writing tests](openhtf-authoring-guide.md): procedures with limits and a verdict.
- [Dashboards and data views](dashboards.md): build the board the buttons live on.

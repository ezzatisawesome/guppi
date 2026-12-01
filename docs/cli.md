# CLI reference

One `guppi` command everywhere. The bench installers build it for you; on any
other machine, install just the CLI with one line
(`curl -fsSL https://github.com/ezzatisawesome/guppi/releases/latest/download/install.sh | bash -s -- cli`,
or `install.ps1 -Cli` on Windows); see [Getting started §6](getting-started.md#6-run-tests-from-your-terminal-optional).
`guppi update` upgrades it to the latest release (and refreshes the skills,
below). A CLI older than the hub it talks to says so on every command's first
request, naming `guppi update`. A CLI that answers `guppi update` with
"Nothing to update here" predates this: re-run its install line once.

`guppi` on its own shows which hub it talks to, whether you're signed in, and
your rigs, then the commands grouped as below (on a bench box with both the
hub and the rack, it starts the bench instead). `guppi help` lists the
commands; groups have their own help: `guppi keys help`, `guppi skills help`,
`guppi control help`, `guppi rack help`, `guppi rack devices help`,
`guppi rack config help`, `guppi rack deps help`. Any command takes `-h`.

Global options (every command, before or after it): `--hub HUB` (just a
bench's hostname or IP such as `condor` or `192.168.1.40`, `cloud`, `local`,
or a URL), `--token TOKEN` (a login token or an [API key](#agents-and-keys);
default: `GUPPI_TOKEN` / config; not needed on a local bench), and `--json`.

## Connect

```
guppi use [HUB] [--force]                # which bench or hub this CLI talks to
guppi login [--headless] [--code] [--password]  # sign the CLI in to your account
guppi rigs                               # list rigs (and whether each is online); with several, pick the default
guppi control [cloud|local|URL|allow|deny]   # the rack on this box (run it there)
```

`guppi use condor` points every later command at that bench and saves it in
`~/.guppi/cli.json`. It takes a hostname (`condor`, `condor.local`), an IP,
`host:port`, a URL, `cloud` or `local`. It checks the hub answers before
saving, and tells you whether you need to sign in:

```
$ guppi use condor
✓ Using condor (http://condor.local:8000) — local bench, no login needed
$ guppi use cloud
✓ Using Guppi Cloud — sign in with: guppi login
```

A hub that doesn't answer isn't saved (`--force` saves it anyway). `guppi use`
with no argument shows the hub in use, where that setting came from, and
whether it answers. The order is: `--hub`, then the `GUPPI_HUB` environment
variable, then what `guppi use` saved, then the rack's agent on a rack box,
then `http://localhost:8000`.

If a command can't reach the hub at all, it says so straight away
(`Can't reach condor at http://condor.local:8000 — is its hub running?`)
rather than retrying. Once a command has reached the hub, a dropped connection
is retried, so a long `guppi run` or `guppi migrate` rides out a blip.

`guppi login` — opens your browser; approve there and the terminal is signed
in. The session is handed back over `127.0.0.1`, so a sign-in link someone
else sends you is useless to them even if you approve it.

On a box with no browser, `--headless` prints a URL you can open anywhere and
polls for the approval. That one *is* phishable — approving a stranger's link
hands them your account — so only approve a `--headless` sign-in you started
yourself. `--code` (emailed one-time code) and `--password` are also there.

One sign-in covers everything, `guppi migrate` included. The session is cached
in `~/.guppi/cli.json` and refreshed silently.

`guppi control` is for the rack box. It re-targets that box's rack (and the
CLI on it) to a hub, and says whether that hub may actuate hardware:

```
guppi control              # show who controls this bench and where data goes
guppi control cloud        # hand the rack (and CLI) to Guppi Cloud
guppi control local        # hand them back to the hub on this box
guppi control <url>        # a self-host agent
guppi control deny         # that hub may view, not actuate
guppi control allow        # let it actuate instruments and run tests again
```

Switching repoints the rack's agent (`GUPPI_AGENT_URL` in `~/.guppi/config.env`
— restart the rack to apply) and the CLI's hub (`~/.guppi/cli.json`) together.
The rig keeps its identity across switches; pairings per agent are remembered,
so flipping back needs no re-claim. On a machine with no rack,
`guppi control <hub>` stops and points you at `guppi use <hub>`.

`guppi control deny` makes the bench **view-only** to whatever hub it follows,
even a paired cloud: telemetry, dashboards, data views and history keep
working, but the rack itself refuses instrument commands, test runs and prompt
answers. Stopping always works — abort, safe shutdown and turning an output
off are never refused. It takes effect on the next command, with no restart,
and only someone on the rack box can change it: the hub can't overrule it.
Add `--view-only` to a switch (`guppi control cloud --view-only`) to pair and
deny in one step. `guppi control` with no argument shows the current setting.

## Data

```
guppi catalog [filter] [--kind signal|capability] [--values] [--all] [--plain] [--rig R]
guppi doctor [--rig R]
guppi query <path…> [--since 1h] [--until now | --run EXECUTION] [--buckets 2000|raw] [--format json|csv] [--rig R]
guppi runs [--since 7d] [--status fail] [--dut SERIAL] [--limit N] [--rig R]
guppi runs EXECUTION [--log [--src test,rack,instrument]] [--bundle [DIR]] [--rig R]
guppi artifacts [ARTIFACT] [--run EXECUTION] [--out [FILE]] [--limit N] [--rig R]
guppi recordings [--since 3d] [--limit N] [--rig R]
```

- `doctor` — what's wrong with the rig in one read, worst first: a latched
  safety trip, offs that didn't go through, devices not answering, degraded
  or dropping their link repeatedly, outputs that are on, a running test; then
  each device's state, rate and hidden groups. Exits 1 on an error (a trip, an
  off that didn't go through, a device down); warnings alone exit 0.
- `catalog --plain` — tab-separated for scripts: kind, path, unit, value
  (JSON), device state, error. Nothing is appended to a value.
- `catalog` — every signal and command the rig exposes, with its real path.
  Use these paths in dashboards, sequences and queries. `--values` adds each
  signal's current value, read live from the rig (narrow it with a filter:
  `guppi catalog psu1 --values`). `--all` lists every setting and command of
  each device, including the groups the catalog leaves out (a scope's decode,
  math, wavegen, ...); filter it as `DEVICE` or `DEVICE.TEXT`. An entry whose
  device isn't reading says so: its `health` is `{state, error}` with state
  `ok`, `degraded`, `quarantined`, `connecting` or `offline` (`guppi rigs`
  reports a rig's the same way, from its heartbeat).
- A command that fails says so in the terminal, and also leaves a trace:
  `~/.guppi/logs/cli.log` (UTC, the telemetry clock) and — when it was about a
  rig the hub can reach — a line on that rig's `system.log`, so the failure
  sits on the timeline next to the readings. Only the command name and the
  error are kept, never the arguments.
- `query` — stored history. Times are ISO 8601, `now`, or a span ago
  (`15m`, `2h`, `3d`). Rolled-up rows carry `v_min`/`v_max`, so a short spike
  survives a long window; `--buckets raw` returns raw samples (capped at
  100k). Text channels (phases, notes, logs such as `psu1.log`) are never
  rolled up: their rows are the raw samples, `value` the string. `--format csv`
  is ready for pandas:
  `guppi query psu1.1.voltage psu1.1.current --since 12h --format csv > soak.csv`.
  `--run EXECUTION` takes the window from a test run instead (`--since`/`--until`
  then can't be given).
- `runs` — test runs, newest first. `--since`, `--status` and `--dut` filter
  them, searching the newest 200 runs (a note on stderr says when older
  matches may be missing). With an id, one run in full, including its
  measurements and time window; `--log` prints its whole log, DEBUG included
  (`--src` keeps some sources, `--json` gives one object per line); `--bundle [DIR]` writes that run's
  `run.json`, `measurements.csv`, `run.log` (the run's log as text: time,
  level, source `test`/`rack`/`instrument`, device, logger, message) and
  captured waveforms (`scope/`, one CSV row per sample) to a folder.
- `artifacts` — captured scope waveforms, screenshots and other files,
  newest first, whether or not a test run took them (`--run` keeps one run's).
  With an id (a prefix is enough), its metadata; `--out [FILE]` saves it: a
  waveform as a CSV of every sample (`t` in seconds from the trigger, `value`) plus a `.json`
  of its metadata, anything else byte for byte.
- `recordings` — the rig's recordings with their start and end times; pass
  those to `query --since/--until` to read one.

`EXECUTION` may be a prefix everywhere; for `--bundle`, omit it to take the latest run.
`DIR` defaults to `run-<date>-<id>/`.

### Change an instrument while it runs

```
guppi set <path> <value> [--rig R]
guppi send <path> [key=value ... | JSON params] [--rig R]
guppi reload-driver <device> [--rig R]
guppi rack restart [--rig R]
```

- `set` changes one setting by its path and prints the value the instrument
  reports afterwards (instruments round: a scope snaps V/div to 1-2-5).
  `guppi set scope1.1.scale 0.5`, `guppi set scope1.timebase_scale 1e-6`,
  `guppi set psu1.1.current 0.2` (the limit), `guppi set awg1.1.frequency 1000`.
  The value is converted to what the setting takes: a number, `on`/`off`, or
  one of its options.
- `send` runs a command: `guppi send scope1.single`,
  `guppi send scope1.measure measurement=vpp channel=1` (each value is read as
  JSON when it parses, else as text), or one JSON object:
  `guppi send scope1.measure '{"measurement": "vpp", "channel": 1}'`.
- `reload-driver` re-imports a device's own driver (a `drivers:` path or
  `GUPPI_DRIVER_PATH`) after you edit it, closes the device and opens it again
  with the new code; the rest of the bench keeps running. Refused while a
  running test uses the device, and for drivers built into Guppi.
- `rack restart` turns every output off and restarts the rack running under
  `guppi up`, so built-in drivers and the rig config load fresh; the hub stays
  up. It works from any terminal, or remotely through the hub. Refused while a
  test runs, while an output is on (`--force` turns them off and restarts),
  if an output won't turn off, or if the rack wasn't started by `guppi up`
  (then stop and start it yourself).
- Anything that stops or restarts a bench (`guppi update`, Ctrl-C in `guppi
  up`, `rack restart`, an installer re-run) goes through one guard: it says
  any test running, output on and client connected, refuses while a test runs
  or an output is on (at a terminal it asks; `--force` skips the question),
  and notes the stop on every rig's timeline with who and why. The hub that
  comes back notes how long it was down and the release it came back as. A
  CLI that loses the hub then says `hub restarting for update (by
  xona@pts/0)` and waits for it, instead of failing.
- Paths come from `guppi catalog <device> --all`. All of these need the hub to be
  allowed to actuate the bench (`guppi control allow`).

### Upload data files

```
guppi upload FILE… [--dry-run] [--rig R] [--device NAME] [--recording [--name NAME]]
                   [--tz ZONE] [--start TIME] [--time-column COL] [--time-format FMT]
                   [--layout wide|long] [--delimiter D] [--decimal .|,] [--skip-rows N]
                   [--unit COL=UNIT]… [--encoding ENC] [--format csv]
guppi uploads [--limit N] [--rig R]
guppi uploads rm <upload id> [--rig R]     # take one back out, to redo it
```

`upload` puts data files (CSV today) into the rig's stored history, on a local
hub or the cloud alike. Each column becomes `<device>.<column>` (the device
defaults to the file name); `--recording` also lists the file as a session on
the timeline. Delimiter,
decimal comma, header, units, layout and the time column and format are
detected — `--dry-run` shows what was picked and writes nothing. Times without
a zone are read in this computer's zone (`--tz` to change); elapsed-time files
need `--start`. The same file twice is one upload. Millions of points are
fine; the CLI shows progress. Details: [Uploading data files](uploading-data.md).

## Run tests

```
guppi run [<test>] [--rig R] [--dut SERIAL] [--step] [--resume-from PHASE] [-v] [-y]
guppi test check <file> [--rig R] [--offline]
guppi abort [--rig R]      # stop the running test
```

`guppi test check` checks a test file without running it: it parses, it has
one module-level `test = …`, OpenHTF's decorators sit on top (another decorator
above them drops the phase's options; one below works only with
`functools.wraps`), and `@htf.PhaseOptions` is on a function the test runs. With a
rig reachable it also checks every `plugs.X`, the literal signal paths in
`measure()` / `read_now()` / `arm_guard()` / `wait_until()`, and the command
names and parameter keys in `invoke()`. `guppi run` on a local file runs the
offline checks first and won't start on an error.

`<test>` is a saved test name (`tests/<slug>.py` in the rig workspace) or a
path to a `.py` file — relative, `~`, or absolute (single-box benches, where
the CLI and rig share a disk). The script's own directory is importable, so a
test living in your firmware repo can import sibling modules and read data
files next to it. Omit it to pick from the rig's saved tests (arrow-key
menu, `1-9` jump). It starts right away — any `prompt()` in the script is
answered inline in your terminal.

- `--rig R` — which rig to run on (default: `GUPPI_RIG`, or the only paired rig).
- `--dut SERIAL` — record the DUT serial on the execution.
- `--step` — pause for confirmation before every phase (debug overlay; the
  gates never appear in the results).
- `-v` — also stream the rack's own INFO lines. By default the run prints the
  test's lines and the rack's warnings and errors; `guppi runs <id> --log`
  has every line either way.
- `--resume-from PHASE` — re-run a finished run from this phase onward
  (see [Writing tests §8](openhtf-authoring-guide.md#8-sweeps-and-resume)).
`guppi abort` (or Ctrl-C during `guppi run`) stops the running test: the
running phase's `finally` / `safe_shutdown()` runs, and the run reads
`stopping` until that phase has actually exited. If it's still stuck 10 s
later, the rack de-energizes the rig itself.

## Dashboards and data views as files

```
guppi ls [prefix]           guppi cat <path>
guppi put <local|-> [path]  guppi rm <path>
guppi pull [dir]            guppi push [dir] [--check]
guppi preview <file|-|path> [--png] [-o out.png]
```

Dashboards (`dashboards/*.json`) and data views (`data-views/*.json`) are
files, so you or a coding agent can edit them like any other file: `pull`
into a folder, change them, `push` back. `push` uploads only files that
differ, and first checks every changed page's shape: if any fails, nothing
is uploaded (`--no-validate` overrides). A page that's open in the app reloads within a few seconds of a
push; if it has unsaved edits there, the app asks whether to keep them or
load the new version. On a local
bench these are the rig's workspace (`pull`/`push` also sync `tests/`); in
the cloud, an org's workspace — the org your rig belongs to (so the team
sees it), or `--org` to pick one; your personal org only when that's unclear.

`preview` draws a dashboard's layout as text, from a local file with no hub
needed (or a workspace path): every block a box at its grid cell and span,
placed the way the app places it, with a panel's title on its border and one
line per graph, readout, toggle or setpoint inside. A box ending in `+N more`
is too small for its contents. It shows layout only, not colours or plots.
`--png` draws the board as a picture instead, the way the app lays it out:
panes and titles, a P&ID's parts with every wire and pipe routed, a
placeholder trace on each plot. It writes the PNG beside the file (or to
`-o`) and prints its path. It needs the `preview` extra
(`pip install 'guppi-cli[preview]'`, not available on Linux ARM); without
it, `--png` says so and prints the text instead.

`push --check` (or `put <file> --check` for one file) checks pages without
uploading anything: the JSON shape and every signal
binding against the rig's catalog, reporting each problem with a JSON pointer
(`/root/children/2/read: unknown signal 'psu1.1.voltagee'`). It exits 1 if
any file has errors.

Dashboards are also checked against Guppi's **design rules** (every graph in a
titled panel, one colour per signal, no empty rows; the full list is in the
`guppi-pages` skill). `push --check` and `put --check` treat a design-rule
finding as an error and exit 1. A plain `push` or `put` does not refuse a page
for it: the page is written and each finding is printed as a warning. Only a
broken shape stops a write. `--no-lint` leaves the design rules out of either. The JSON Schemas for both formats are in `contracts/`
(`dashboard.schema.json`, `data-view.schema.json`) and served by the hub at
`/schemas/dashboard` and `/schemas/data-view`.

## AI apps

AI apps with a terminal (Claude Code, Codex, Gemini CLI, Cursor) use this CLI
as you: nothing to set up beyond `guppi login`. Codex's sandbox blocks the
network, so approve its first `guppi` call outside the sandbox, or set
`network_access = true` under `[sandbox_workspace_write]` in
`~/.codex/config.toml`. A `guppi` an AI app runs says so (another app: set
`GUPPI_AGENT=<its name>`), and the bench holds it to the AI rules below.

ChatGPT, claude.ai and Claude Desktop use the hosted connector: add
`https://mcp.guppidev.com/mcp` as a custom connector, sign in to Guppi, and
pick what the app may do, on which bench and for how long (at most 90 days).
The app gets a Guppi key holding exactly that, listed with your other keys.
It asks you before any tool that moves hardware.

An app approved to run tests or touch instruments also needs the bench's own
yes: `guppi control allow --agents` on the bench box (`deny --agents` takes it
back). Turning things off and stopping a test always
work, and an app on a key never sends raw SCPI or clears or disarms the safety
limits. An AI app in your own terminal is you at work: nothing is blocked, and
what it does is labeled as an AI's.

## Keys

Every key that can act as your account is listed in one place, in Settings ›
Keys & AI apps and here: AI apps' (made when you approve one), bench boxes'
(made when you link one) and the ones you make for scripts.

```
guppi keys ls                       every key: kind, scopes, bench, end date, last use
guppi keys activity <id>            what a key changed or commanded, and how it went
guppi keys delete <id>              end it now (an AI app is disconnected)
guppi keys create --name ci --scope read,write [--rig R | --org O] [--days N]
```

A key you make acts as your account, limited to `read` (catalog, signals,
history, runs, workspace files) or `read,write` (also create, change and
delete dashboards, data views, docs and folders), and lasts `--days` (default
30, at most 90). Running tests or touching instruments is only ever an AI
app's, approved by you when you connect it. Keys never send raw SCPI, manage
keys, or reach account and org administration. A key pinned to a rig
or org stays there. The token prints once; use it as `GUPPI_TOKEN` or
`--token`. Keys work on a local bench too, where they keep their limits even
though the bench itself needs no login.

Scripts and coding agents:

- `--json` prints one JSON document on stdout; every error, a mistyped flag
  included, prints as `{"error": ..., "message": ...}` on stderr.
- An execution id may be shortened to any unique prefix (the 8 characters
  `guppi run` prints) wherever a command takes one.
- Nothing prompts without a terminal. A command that would ask fails instead
  and names the flag to pass (`-y`, `--yes`). On a box with no browser, sign in
  with `guppi login --headless`. Give scripts and agents an API key
  (`guppi keys create`) as `GUPPI_TOKEN` — note that keys are refused on
  `guppi migrate`, which needs a signed-in account.
- `guppi run` exits `0` pass, `1` fail, `2` error, `3` aborted, and its last
  lines are the verdict and a link that opens the run in the app
  (`<app>/?rig=<rig>&run=<execution_id>`). The app URL is `GUPPI_APP_URL`,
  else cli.json `app`, else what the hub reports as `platform_url` on
  `/health` (its `PLATFORM_URL` setting; remembered in cli.json `app` so later
  commands don't ask again), else the hub itself (a bench hub serves its own
  app).

To set up Claude Code: `guppi skills install` copies six skills into
`~/.claude/skills` — `guppi-pages` (build and edit dashboards and data views as
files), `guppi-dashboard-design` (lay out a dashboard that reads well), `guppi-analysis` (query history and runs into pandas),
`guppi-rig-setup` (declare a bench and troubleshoot it), `guppi-driver` (write a
driver for an unsupported instrument) and `write-openhtf-test` (write, run and
debug OpenHTF test scripts). They ship with the CLI; `guppi update` refreshes
them wherever `guppi skills install` put them (`--dir` places included), and
`guppi skills update` does just that.

## Bench box

These are listed only on a machine with the hub or the rack installed.

```
guppi hub                  # start the hub: NATS + PostgREST + hub, foreground
guppi rack                 # start the rack: scan hardware, pair, stream
```

Both run in the foreground — Ctrl-C stops them. The hyphenated names
`guppi-hub` / `guppi-rack` are the same programs.

```
guppi update [--force]     # stop a bench running here under guppi up (the restart
                           #   guard: refused under a run or an output on; asks),
                           #   re-run the installer for whatever this box has;
                           #   data untouched, rollback if the hub fails to start;
                           #   then refresh the skills
guppi uninstall [-y]       # remove hub/rack; data kept unless GUPPI_PURGE_DATA=1
```

```
guppi migrate [--since DATE] [--org O] [--dry-run]  # copy local bench history to the cloud
guppi unpair [--yes]                     # un-pair this rig from your account
```

`guppi migrate` — migrates telemetry and runs from the local bench database
to Guppi Cloud. Sign in once with `guppi login` first. Works without pairing
the rig; pairing later adopts the same history. Progress commits per batch,
so Ctrl-C is safe and a re-run resumes where it left off.

The org follows the rig: a rig the cloud already knows imports into its own
org, so a team bench lands where the team can see it. `--org` only applies to
a rig the cloud has never seen (your personal org otherwise). Useful flags:
`--since`, `--batch`, `--org`, `--dry-run`. (`guppi import` still works and
runs `migrate`.)

`guppi unpair` — removes the rig from your account. History is kept; only
the account that paired the rig can unpair it.

### Rig configuration (on the rack box)

```
guppi rack config check    # validate ~/.guppi/rig_config.yml (parse + schema + scan)
guppi rack config check --no-scan   # validate without probing hardware
guppi rack devices         # show devices declared in rig_config.yml
guppi rack devices scan    # print discovered hardware (stable paths), write nothing
```

Adding, editing and switching instruments on or off happens in Guppi itself:
open the rig and choose **Instruments**. It works the same on a bench's own
local site and in the cloud. You can scan for what's plugged in, test an
address before saving, and switch an instrument off without losing its
settings. `rig_config.yml` on the rack stays the source of truth — every change
is written there, comments and all.

See [Configuring your rig](rig-config.md) for the full file reference.

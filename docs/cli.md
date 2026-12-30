# CLI reference

`guppi` is the command you type in a terminal to do what the app does: connect
to a rig, read its history, change an instrument, run a test, and edit pages as
files. It's the same command on your laptop and on the rig's box (the computer your
instruments plug into). To install it
on its own, see [The CLI on another machine](install.md#the-cli-on-another-machine).

Two words come up often. The **hub** is the server that keeps your pages, runs
and history: either on the rig's box or Guppi Cloud. The **rack** is the Guppi
program on the rig's box that talks to the instruments.

## Most used commands

| Command | What it does |
| --- | --- |
| `guppi login` | Sign in through your browser. |
| `guppi use condor` | Talk to the rig named condor from now on. |
| `guppi catalog psu1 --values` | List what `psu1` reads and does, with live values. |
| `guppi query psu1.1.voltage --since 2h --format csv > v.csv` | Save the last 2 hours of a reading to a CSV file. |
| `guppi set psu1.1.current 0.2` | Change a setting and print what the instrument reads back. |
| `guppi run check_rail --serial SN-0042` | Run a test on board SN-0042. |
| `guppi runs --serial SN-0042` | List that board's runs, newest first. |
| `guppi doctor` | Show what's wrong with the rig, worst first. |

## Get help and updates

| Command | What it does |
| --- | --- |
| `guppi` | Show the hub, who's signed in and the rigs. On the rig's box, start the hub and rack. |
| `guppi help` | List commands. Groups have their own (`guppi keys help`). Any command takes `-h`. |
| `guppi --version` | Print the version. |
| `guppi update [--force]` | Upgrade and refresh the skills. A CLI older than its hub asks for this. See [Update](install.md#update). |

### Options every command takes

| Option | What it does |
| --- | --- |
| `--hub HUB` | Talk to this hub: a hostname or IP (`condor`, `192.168.1.40`), `cloud`, `local`, or a URL. |
| `--token TOKEN` | Sign in with a login token or [API key](#create-an-api-key). Default: `GUPPI_TOKEN`, then the saved sign-in. A local hub needs none. |
| `--json` | Print the result as one JSON document, for scripts. Errors print as `{"error", "message"}` on the error stream (stderr). |

In a script, with no terminal, nothing asks a question: a command that would ask
fails instead and names the flag that answers it (`-y`).

## Connect to a rig

| Command | What it does |
| --- | --- |
| `guppi use [HUB\|RIG] [--force]` | Save the hub and rig to talk to, if it answers (`--force`: save it anyway). With several rigs, name one or pick from a menu. No argument shows the current one. |
| `guppi login [--headless] [--code] [--password]` | Sign in through your browser. `--headless`: this computer has no browser; `--code`: sign in with an emailed code. |
| `guppi link <link\|id> [--org O]` | Approve a link a rack printed. |
| `guppi rigs` | List rigs and whether each is online. |

Which hub a command talks to, first match wins: `--hub`, `GUPPI_HUB`, `guppi use`,
the rack's hub (on the rig's box), then `http://localhost:8000`. `guppi use`
saves to `~/.guppi/cli.json`.

### Choose the hub and allow control

Run `guppi control` on the rig's box. It sets which hub the rack follows, and
whether that hub may switch outputs and run tests. With no argument it shows both.

| Argument | What it does |
| --- | --- |
| `cloud` / `local` / `<url>` | Point the rack and the CLI on the rig's box at that hub. Restart the rack to apply. `--org O` picks the org; `--view-only` also runs `deny`. |
| `allow` / `deny` | Let the hub change instruments and run tests, or make the rig view-only (commands, runs and prompt answers are refused). Stop and outputs-off always work. |
| `--agents` | With `allow` or `deny`: let [AI apps](#connect-an-ai-app) using a key do the same, or refuse them. |

## Find signals and check the rig

All take `--rig R`.

| Command | What it does |
| --- | --- |
| `guppi catalog [filter] [--kind signal\|command]` | List every signal (reading) and command, with its path. `--values`: add live values. `--all`: every setting and command (filter `DEVICE` or `DEVICE.TEXT`). `--docs`: the driver's setup order and methods. `--plain`: tab-separated. |
| `guppi doctor` | Show what's wrong, worst first. Exits 1 on an error. |

## Read history and captures

All take `--rig R`; ids accept any unique prefix.

| Command | What it does |
| --- | --- |
| `guppi query <path\|glob…> [--format json\|csv]` | Print stored readings. See the time options below. |
| `guppi artifacts [ID] [--run ID] [--out [FILE]] [--limit N]` | List or save captures. A waveform saves as CSV (`t`, `value`, `t_epoch`) plus a JSON file of its settings. |
| `guppi recordings [rename\|rm] [--since] [--limit N]` | List, rename or delete recordings. `rm` keeps the readings. To file one: `guppi folders add ID FOLDER`. |
| `guppi signals ls\|rename\|merge\|rm` | Manage stored signals. `rename OLD NEW` and `merge OLD… --into NEW [--force]` keep every sample and update pages. `rm` saves a CSV backup first. |

`guppi query` options:

- `--since` and `--until`: an ISO 8601 time, `now`, or a span ago (`15m`, `2h`, `3d`). Default: the last hour.
- `--run ID`: the window that run took.
- `--buckets N|raw`: `raw` is every sample, at most 100k. Otherwise readings are
  rolled up into N buckets (default 2000), each row with `v_min`/`v_max`.

Failures log to `~/.guppi/logs/cli.log` and the rig's `system.log`.

### Upload data files

`guppi upload FILE… [flags]` adds CSV or `.xlsx` files (or either inside a
`.zip`/`.tar.gz`/`.gz`) to the rig's history. Each column becomes
`<device>.<column>`. `guppi uploads [--limit N]` lists uploads; `guppi uploads rm <id>`
removes one. Flags: [Uploading data files](uploading-data.md).

## Change an instrument while it runs

All take `--rig R`. When the hub is on another machine (Guppi Cloud, a hub on
your network), they need `guppi control allow` on the rig's box first. They also
reach [scripts on the rig](scripts.md). To find paths: `guppi catalog <device> --all`.

| Command | What it does |
| --- | --- |
| `guppi set <path> <value>` | Change a setting and print the value read back: `guppi set scope1.1.scale 0.5`. Turns the value into a number, `on`/`off` or an option. Refuses a setting the current mode doesn't use; never switches modes. |
| `guppi send <path> [key=value … \| JSON]` | Run a command: `guppi send psu1.1.set_output enabled=true`. |
| `guppi keep <path…> [--stop]` | Start or stop storing readings: `guppi keep scope1.1.vavg`. Same as ticking them in the instrument's Readings grid. |
| `guppi scpi <device> '<command>' [--energize] [--timeout S]` | Send raw SCPI, then read the error queue. Add `--energize` for a command that changes an output. Needs a signed-in account, not an API key. |
| `guppi reload-driver <device>` | Reload a custom driver you edited. Refused while a test runs. Other devices keep running. |
| `guppi rack restart [--force]` | Turn outputs off and restart the rack under `guppi up`. |

`rack restart`, `guppi update`, Ctrl-C in `guppi up` and running the installer
again are refused while a test runs or an output is on. At a terminal they ask
first; `--force` skips the question.

## Run a test

All take `--rig R`, a name or an id (default: `GUPPI_RIG`, or the only paired rig).

| Command | What it does |
| --- | --- |
| `guppi run [<test>] [flags]` | Run a saved test or a local `.py` file: `guppi run check_rail --serial SN-0042`. No argument: pick from a menu. |
| `guppi test check <file> [--offline]` | Check a test without running it. |
| `guppi abort` | Stop the running test. |
| `guppi safety clear` | Clear a safety trip so the rig runs tests again. |

| `guppi run` flag | What it does |
| --- | --- |
| `--serial SERIAL` | Record the board's serial. Without it, the run takes the serial of the rig's last run. |
| `--param K=V` | Set a `guppi.param`. Repeatable. The run is named by them (`load_step · ch=2`). |
| `--title T`, `--tag T` | Name and tag the run. |
| `--step` | Pause before every phase. |
| `--resume-from PHASE` | Re-run from this phase on. See [Write a test](openhtf-authoring-guide.md#8-sweeps-and-resume). |
| `-v` | Also show the rack's INFO lines. |

While it runs:

- Prompts are answered in the terminal, or in the app when there is no terminal.
- When it ends, a link to the run prints. The exit code is `0` pass, `1` fail,
  `2` error, `3` aborted.
- Ctrl-C works like `guppi abort`: the phase's `finally` runs. If it's still
  stuck after 10 s, the rig's outputs are turned off.
- If the hub drops out briefly, `guppi run` waits. After 30 s it exits `2` and
  the run carries on (`guppi runs <id>`).

Good to know:

- `guppi run ./my_test.py` runs a file outside `tests/` only with a local hub,
  and only if the file is on the rig's box.
- A test is named by its file. A renamed file is a new test, and earlier runs
  keep the old name. `guppi folders add TEST FOLDER` files a test;
  `guppi tests rm TEST [--with-runs]` takes it out of its folders.
- Notes: `rig.note()` in a test or `guppi note add "…"` marks the timeline;
  `guppi serials note` notes a board ([Tables](tables.md)).

## Find and label runs

All take `--rig R`; ids accept any unique prefix.

| Command | What it does |
| --- | --- |
| `guppi runs [-q TEXT] [--test] [--tag] [--param K=V] [--status] [--since] [--serial] [--folder] [--limit N]` | List runs, newest first. Filters search every run; `--limit` (default 20) caps the list. |
| `guppi runs ID [--log [--src test,rack,instrument]]` | Show one run, or its log. |
| `guppi runs [ID] --bundle [DIR]` | Save the run's files to a folder: `run.json`, `measurements.csv`, `run.log`, `scope/`. No id: the latest run. |
| `guppi runs rename ID "TITLE"`, `tag ID TAG… [--untag TAG…]` | Name or tag a run. |
| `guppi runs set ID result=pass\|fail\|partial\|recorded note="why"` | Change a run's result. The rig's own result is kept too. |
| `guppi runs set ID serial=SN` | Say which board a run ran on (`serial=` says it ran on none). Later runs on the rig take it. |
| `guppi runs rm ID…` | Delete runs and their captures. With filters, it asks first. |

## Track boards and add notes

| Command | What it does |
| --- | --- |
| `guppi note add\|list\|edit\|rm` | Notes on the rig's timeline: `guppi note add "OCP tripped" --at TIME`. In a test: `rig.note(text, t)`. |
| `guppi serials list\|show\|add\|set\|note\|fixed\|rm` | Boards by serial, and your own lists: `guppi serials show SN-0145`, `guppi serials note SN-0145 "Swapped R12" --tag Rework`. Add `--of list:Fixtures` for a list. See [Tables](tables.md). |

## Sort tests and pages into folders

| Command | What it does |
| --- | --- |
| `guppi tests ls\|set\|rm` | `set TEST view=VIEW` sets the data view its runs open in. |
| `guppi folders ls\|new\|rename\|mv\|rm\|add\|drop` | `add THING FOLDER` files a page, test or recording; `rm` moves a folder to the Trash. |

## Edit pages as files

Dashboards (`dashboards/*.json`), data views (`data-views/*.json`), docs
(`docs/*.md`) and tests (`tests/*.py`) are files. Pull them, edit them, push them back:

```
guppi pull ws && guppi push ws --check && guppi push ws
```

| Command | What it does |
| --- | --- |
| `guppi ls [prefix] [--refs FILE]` | List files. `--refs`: the docs and folders that use a file. |
| `guppi cat <path>` / `guppi rm <path>` | Print or delete a file. |
| `guppi put <local\|-> [path] [--check] [--folder PATH]` | Upload one file, and file it in a folder. Says so when it is in none. |
| `guppi pull [dir]` | Download the workspace. |
| `guppi push [dir] [--check] [--folder PATH] [--force] [--no-validate] [--no-lint]` | Upload the files you changed. `--folder` files the new ones. `--force` overwrites edits made in the app since you pulled. |
| `guppi preview <file\|-\|path> [--png] [-o out.png] [--live \| --run ID \| --values FILE]` | Draw a dashboard, a data view with its recorded data, or a doc's plots, to see it before pushing. See below. |
| `guppi image <file>` | Store an image for a doc and print the markdown that shows it. |

Checking before you push:

- `--check` checks each file without uploading: its shape, that its signals
  exist on the rig, and the design rules. It exits 1 on an error.
- A broken shape blocks the push; design-rule findings only warn.
  `--no-validate` skips the shape check, `--no-lint` the design rules.
- `--org O` picks a cloud org (default: your rig's). An API key skips `tests/`.
- The file formats: `/schemas/dashboard`, `/schemas/data-view` on the hub.

`guppi preview`: `--png` needs the preview extra. Without it, the text layout
prints, with the command that installs it (a release install: `guppi update`).
Not on Linux ARM. `--live` fills in the rig's values; `--run ID` draws a dashboard as it stood in
a past run, graphs included; `--values` takes JSON like
`{"psu1.1.output": true}`. A data view is always a PNG, and the command names
traces with no data, traces that never move and windows that are mostly idle.

### Query a PCB from the terminal

`guppi board nets|net|part|between|ls|share|unshare|map|ask|asks` look up nets
and parts in a `.kicad_pcb` file and ask the person at the bench to probe. See
[Query from the terminal](pcb.md#query-from-the-terminal).

## Connect an AI app

Terminal AI apps (Claude Code, Codex, Gemini CLI, Cursor) use the CLI as you,
after `guppi login`. What they do is labelled as an AI's. For another app, set
`GUPPI_AGENT=<name>`. Codex blocks the network: approve its first `guppi` call
outside the sandbox, or set `network_access = true` under
`[sandbox_workspace_write]` in `~/.codex/config.toml`.

ChatGPT, claude.ai and Claude Desktop use the hosted connector. It reaches only
Guppi Cloud rigs (`guppi control cloud` moves one there):

1. Add `https://mcp.guppidev.com/mcp` as a custom connector.
2. Sign in and choose what it may do, on which rig, for up to 90 days.
3. To let it run tests or touch instruments: `guppi control allow --agents` on the rig's box.
4. To see or end what it may do: **Settings › Keys & AI apps**, or `guppi keys ls`,
   `guppi keys activity <id>` and `guppi keys delete <id>`. `guppi control` on the
   rig's box shows whether AI apps may change hardware.

It asks before moving hardware and can never send SCPI or clear safety limits.
What it can do: [MCP tools](mcp-tools.md).

`guppi skills install [--dir DIR]` copies Guppi's skills (instructions AI apps
read) into `~/.claude/skills`; `guppi skills ls` lists them, `guppi skills update`
refreshes them. A newer `guppi` also refreshes the copies it installed the next
time it runs, except ones you edited.

## Create an API key

A key lets a script act as you. Keys are listed here and in **Settings › Keys & AI apps**.

| Command | What it does |
| --- | --- |
| `guppi keys create --name N [--scope read[,write]] [--rig R \| --org O] [--days N]` | Make a key for a script. The token prints once. See below. |
| `guppi keys ls` | List keys: kind, what they may do, rig, end date, last use. |
| `guppi keys activity <id>` | Show what a key changed or commanded. |
| `guppi keys delete <id>` | End a key now. |

`guppi keys create` options:

- `--scope`: `read` (the default) reads everything; `write` also edits pages, docs and folders.
- `--days`: how long it lasts. Default 30, at most 90.
- Use the token as `GUPPI_TOKEN`, or over HTTP as `Authorization: Bearer gk_…`.

Keys can't touch instruments, send SCPI, manage keys or run `guppi migrate`.
A hub serves its HTTP API reference at `http://<hub>:8000/docs` (OpenAPI: `/openapi.json`).

## On the rig's box

These run where the hub or rack is installed.

| Command | What it does |
| --- | --- |
| `guppi up [--no-split]` | Start the hub and rack. See [Run Guppi in the background](install.md#run-guppi-in-the-background). |
| `guppi rack` | Start the rack alone. |
| `guppi rack unlink [--force] [--new-id]` | Unlink from the hub (history stays). `--new-id` starts over as a new rig. |
| `guppi uninstall [-y]` | Remove the hub and rack. Data is kept unless `GUPPI_PURGE_DATA=1`. |
| `guppi migrate [--since DATE] [--org O] [--include-artifacts] [--dry-run]` | Copy the rig's box's history to Guppi Cloud. See below. |
| `guppi migrate --rig-id ID` | Copy an earlier rig id's history (one a reinstall left behind). |
| `guppi unpair [RIG] [--yes]` | Remove the rig from your account. History is kept. |

`guppi migrate`:

- Needs `guppi login`, not pairing. Running it again picks up where it stopped.
- `--include-artifacts` copies captures too.
- `--org` applies only to a rig the cloud hasn't seen yet.
- `--local-dsn`: the local Postgres database (default: `GUPPI_LOCAL_DSN`, then
  the installed hub's). `--cloud-hub`: the cloud URL (default: `GUPPI_CLOUD_HUB`).

### Check the rig config

| Command | What it does |
| --- | --- |
| `guppi rack config check [--no-scan]` | Check `~/.guppi/rig_config.yml`. `--no-scan` skips looking for hardware. |
| `guppi rack devices` | List the devices in the config. |
| `guppi rack devices scan` | List the hardware it finds, with stable addresses. Writes nothing. |
| `guppi rack deps install <extra>`, `guppi rack deps list` | Install or list the extra packages some drivers need. |

Add and edit instruments in the app under **Devices**. See [Configuring your rig](rig-config.md).

## All commands

Every command, with the first line of its help. `guppi <command> -h` shows its flags.

<!-- gen:cli-commands -->
| Command | What it does |
| --- | --- |
| `guppi use` | Show or set which hub and rig this CLI talks to. |
| `guppi login` | Sign the CLI in to your Guppi account. |
| `guppi link` | Approve a link a box printed (its link or id), from this signed-in CLI. |
| `guppi rigs` | List paired rigs. |
| `guppi control` | On the rig's box: which hub the rack follows, and whether that hub may switch outputs and run tests. |
| `guppi run` | Run a test — prompts answered inline. |
| `guppi test check` | Check a test without running it: syntax, OpenHTF decorators, and (with a rig) plug ids, signal paths and command parameters. |
| `guppi abort` | Abort the running test. |
| `guppi safety` | Clear a safety trip so the rig runs tests again. |
| `guppi up` | Start the hub and the rack together; one Ctrl-C stops both. |
| `guppi keys create` | Create a key (the token prints once). |
| `guppi keys ls` | Every key: AI apps', rigs', yours. |
| `guppi keys activity` | What a key changed or commanded. |
| `guppi keys delete` | End a key now. |
| `guppi skills ls` | List the bundled skills. |
| `guppi skills install` | Copy the skills to ~/.claude/skills. |
| `guppi skills update` | Refresh the skills wherever install put them. |
| `guppi catalog` | A rig's signals and commands (real paths), optionally with live values. |
| `guppi scpi` | Send one raw SCPI command to an instrument and read its error queue. |
| `guppi set` | Change one instrument setting while it runs, and read it back. |
| `guppi keep` | Start storing readings by path (a scope's 1.vavg, a DAQ's 101.reading). |
| `guppi reload-driver` | Reload one device's own driver after editing it, no rack restart. |
| `guppi doctor` | What's wrong with the rig: trips, devices down or flapping, outputs on. |
| `guppi send` | Run one instrument command (an action, or a set_* with its params). |
| `guppi query` | Stored readings for signals over a time window (JSON or CSV). |
| `guppi runs` | A rig's test runs: find, show, rename, tag, delete, or write a bundle. |
| `guppi artifacts` | Captured scope waveforms, screenshots and files: list, show, save. |
| `guppi recordings` | A rig's recordings: list, rename, delete. |
| `guppi upload` | Upload data files into a rig's history (local hub or cloud). |
| `guppi uploads` | Files uploaded into a rig's history; rm one to redo it. |
| `guppi note add` | Add a note (now, or --at any time). |
| `guppi note list` | List notes, oldest first. |
| `guppi note edit` | Change a note's text and/or time. |
| `guppi note rm` | Delete a note. |
| `guppi serials list` | The table's rows. |
| `guppi serials show` | One row: its details, notes and runs. |
| `guppi serials add` | Add rows (boards before they run, rows of a list). |
| `guppi serials set` | Fill a row's details. |
| `guppi serials note` | Write a note on a row: a rework, a defect. |
| `guppi serials rm` | Take out a row someone added (a list's; a board no run carries). |
| `guppi serials fixed` | Mark a defect fixed. |
| `guppi board nets` | Every net: pins, where to probe, nearest ground. |
| `guppi board net` | One net: every pin, where to probe, nearest ground. |
| `guppi board part` | One part: value, footprint, each pin's net. |
| `guppi board ls` | The PCB items in the Folders panel. |
| `guppi board share` | Share a PCB's board index with the workspace (not the file). |
| `guppi board unshare` | Take a PCB's board index back off the workspace. |
| `guppi board map` | Say which rig signal reads a net (none clears it). |
| `guppi board ask` | Ask the person at the bench to probe a net, shown on the PCB. |
| `guppi board asks` | The PCB's probe requests and whether they're answered. |
| `guppi board between` | The parts with a pin on both nets. |
| `guppi folders` | Your folders (the Folders panel): ls, new, rename, mv, rm, add, drop. |
| `guppi tests` | Tests and the folders they're filed in: ls, show, set, rm. |
| `guppi signals ls` | Stored signals, most samples first. |
| `guppi signals rename` | Rename a stored signal, keeping every sample. |
| `guppi signals merge` | Merge stored signals into one, keeping every sample. |
| `guppi signals rm` | Delete stored signals (a CSV backup first). |
| `guppi ls` | List workspace files (dashboards, data views, docs, tests). |
| `guppi cat` | Print a workspace file. |
| `guppi put` | Write one file into the workspace (pages and tests are checked first). |
| `guppi preview` | Draw a dashboard as text, or as a PNG (--png), to see it before pushing. |
| `guppi image` | Store an image for docs; prints the markdown that shows it. |
| `guppi rm` | Delete a workspace file. |
| `guppi pull` | Copy dashboards/, data-views/, docs/ (and tests/) into a folder. |
| `guppi push` | Upload a folder's changed pages and tests (checked first). |
| `guppi unpair` | Un-pair a rig from this account (history is kept). |
| `guppi migrate` | Import this rig's local history into your cloud org (no rig pairing). |
| `guppi update` | Update this box's hub/rack by re-running the installer. |
| `guppi uninstall` | Remove this box's hub/rack (data kept unless GUPPI_PURGE_DATA=1). |
| `guppi rack` | Start the rack (the default). |
| `guppi rack restart` | Turn every output off and restart the rack (reloads drivers and rig_config.yml). |
| `guppi rack devices` | Show devices declared in rig_config.yml (add, edit, on/off: the web UI, Devices). |
| `guppi rack devices scan` | Print discovered hardware, write nothing. |
| `guppi rack config check` | Validate rig_config.yml (format, keys, hardware scan); `--no-scan`: validate without probing hardware. |
| `guppi rack deps install` | Install a driver's optional dependencies (e.g. 'daq' MCC, 'labjack', 'nidaq', 'can' DroneCAN) into the rack's own Python environment. |
| `guppi rack deps list` | Show the available driver extras. |
| `guppi rack verify` | Walk a driver on the real instrument: read, change, read back and restore every setting (stop the rack first; --all for every device, --out-dir for reports). |
| `guppi rack forget` | Ask again what verify saw a unit leave unanswered (nothing is sent; applies at the device's next connect). |
| `guppi rack unlink` | Unlink this rig from the hub it follows (no account needed; history is kept there); `--force`: the same with the rack running (then stop it); `--new-id`: unlink, then start over as a new rig (for a rig linked into an account it doesn't belong in). |
<!-- /gen:cli-commands -->

# CLI reference

One `guppi` command runs everywhere. To install it alone, see [The CLI on another machine](install.md#the-cli-on-another-machine).

| Command | What it does |
| --- | --- |
| `guppi` | Show hub, sign-in and rigs. On a bench box, start the bench. |
| `guppi help` | List commands. Groups have their own (`guppi keys help`). Any command takes `-h`. |
| `guppi --version` | Print the version. |
| `guppi update [--force]` | Upgrade and refresh the skills. A CLI older than its hub asks for this. See [Update](install.md#update). |

| Global option | Meaning |
| --- | --- |
| `--hub HUB` | A hostname or IP (`condor`, `192.168.1.40`), `cloud`, `local`, or a URL. |
| `--token TOKEN` | A login token or [API key](#keys). Default: `GUPPI_TOKEN`, then saved config. A local bench needs none. |
| `--json` | One JSON document on stdout; errors as `{"error", "message"}` on stderr. |

Without a terminal, nothing prompts: a command that would ask fails and names the flag (`-y`).

## Connect

| Command | What it does |
| --- | --- |
| `guppi use [HUB] [--force]` | Save the hub, if it answers (`--force`: anyway). No argument shows it. |
| `guppi login [--headless] [--code] [--password]` | Sign in through your browser. `--headless`: no browser on this box; `--code`: emailed code. |
| `guppi link <link\|id> [--org O]` | Approve a link a rack printed. |
| `guppi rigs` | List rigs and whether each is online; with several, pick the default. |

Hub order: `--hub`, `GUPPI_HUB`, `guppi use`, the rack's hub on a rack box, then
`http://localhost:8000`. Saved in `~/.guppi/cli.json`.

### guppi control

On the rack box: which hub the rack follows, and whether it may actuate hardware.
No argument shows both.

| Argument | Effect |
| --- | --- |
| `cloud` / `local` / `<url>` | Point the rack and this box's CLI at that hub. Restart the rack to apply. `--org O` picks the org; `--view-only` also runs `deny`. |
| `allow` / `deny` | Let the hub actuate instruments and run tests, or make the bench view-only (commands, runs and prompt answers refused). Stop and outputs-off always work. |
| `--agents` | With `allow`/`deny`: allow or refuse [AI apps](#ai-apps) on keys. |

## Data

All take `--rig R`; ids accept any unique prefix.

| Command | What it does |
| --- | --- |
| `guppi catalog [filter] [--kind signal\|capability]` | List every signal and command with its path. `--values`: live values. `--all`: every setting and command (filter `DEVICE` or `DEVICE.TEXT`). `--docs`: the driver's setup order and methods. `--plain`: tab-separated. |
| `guppi doctor` | What's wrong, worst first. Exits 1 on an error. |
| `guppi query <path\|glob…> [--format json\|csv]` | Stored history. `--since`/`--until`: ISO 8601, `now`, or ago (`15m`, `2h`, `3d`); default last hour. `--run ID`: the run's window. `--buckets N\|raw`: raw is max 100k samples; rolled-up rows carry `v_min`/`v_max`. |
| `guppi runs [-q TEXT] [--test] [--tag] [--param K=V] [--status] [--since] [--dut] [--folder] [--limit N]` | List runs, newest first. Filters search the newest 200. |
| `guppi runs ID [--log [--src test,rack,instrument]]` | One run, or its log. |
| `guppi runs [ID] --bundle [DIR]` | Write `run.json`, `measurements.csv`, `run.log`, `scope/`. No id: latest. |
| `guppi runs rename ID "TITLE"`, `tag ID TAG… [--untag TAG…]` | Name or tag a run. |
| `guppi runs set ID result=pass\|fail\|partial\|recorded note="why"` | Override a result; the rig's verdict is kept. |
| `guppi runs set ID serial=SN` | Say which board a run ran on (`serial=` says it ran on none). Later runs on the rig take it. |
| `guppi runs rm ID…` | Delete runs and captures. With filters, asks first. |
| `guppi tests ls\|mv\|set\|rm` | `mv TEST FOLDER` files a test; `set TEST view=VIEW` sets where its runs open. |
| `guppi folders ls\|new\|rename\|mv\|rm\|add\|drop` | `add PAGE FOLDER` files a page; `rm` moves to Trash. |
| `guppi artifacts [ID] [--run ID] [--out [FILE]] [--limit N]` | List or save captures. Waveforms: CSV (`t`, `value`, `t_epoch`) plus metadata JSON. |
| `guppi recordings [rename\|mv\|rm] [--since] [--limit N]` | Recordings. `rm` keeps the telemetry. |
| `guppi channels ls\|rename\|merge\|rm` | `rename OLD NEW`, `merge OLD… --into NEW [--force]` keep samples and update pages. `rm` backs up to CSV. |
| `guppi note add\|list\|edit\|rm` | Timeline notes: `note add "OCP tripped" --at TIME`. Tests: `guppi.note(text, t)`. |
| `guppi track list\|show\|add\|set\|note\|fixed\|rm` | Boards by serial and your own lists: `track show SN-0145`, `track note SN-0145 "Swapped R12" --tag Rework`. `--of list:Fixtures` for a list. See [Tables](tables.md). |

Failures log to `~/.guppi/logs/cli.log` and the rig's `system.log`.

### Change an instrument while it runs

All take `--rig R`, need `guppi control allow`, and also reach [scripts on the rig](scripts.md). Paths: `guppi catalog <device> --all`.

| Command | What it does |
| --- | --- |
| `guppi set <path> <value>` | Change a setting; prints the value read back. Converts to a number, `on`/`off` or an option. Refuses a setting outside its mode; never switches modes. |
| `guppi send <path> [key=value … \| JSON]` | Run a command. |
| `guppi record <path…> [--stop]` | Start or stop recording readings. |
| `guppi scpi <device> '<command>' [--energize] [--timeout S]` | Raw SCPI, then the error queue. `--energize` for a command that changes an output. Needs a signed-in account, not an API key. |
| `guppi reload-driver <device>` | Reload an edited custom driver; refused while a test runs. Other devices keep running. |
| `guppi rack restart [--force]` | Outputs off, restart the rack under `guppi up`. |

`rack restart`, `guppi update`, Ctrl-C in `guppi up` and an installer re-run are
refused while a test runs or an output is on; at a terminal they ask, `--force` skips.

### Upload data files

`guppi upload FILE… [flags]` adds CSV or `.xlsx` (or either in `.zip`/`.tar.gz`/`.gz`)
to the rig's history; each column becomes `<device>.<column>`. `guppi uploads [--limit N]`
lists, `guppi uploads rm <id>` removes. Flags: [Uploading data files](uploading-data.md).

## Run tests

All take `--rig R` (default: `GUPPI_RIG`, or the only paired rig).

| Command | What it does |
| --- | --- |
| `guppi run [<test>] [flags]` | Run a saved test or a local `.py`. No argument: a menu. |
| `guppi test check <file> [--offline]` | Check a test without running it. |
| `guppi abort` | Stop the running test. |
| `guppi safety clear` | Clear a latched safety trip. |

| `guppi run` flag | Meaning |
| --- | --- |
| `--dut SERIAL` | Record the DUT serial. Without it, the run takes the rig's last run's. |
| `--param K=V` | Set a `guppi.param`. Repeatable; names the run (`load_step · ch=2`). |
| `--title T`, `--tag T` | Name and tag the run. |
| `--step` | Pause before every phase. |
| `--resume-from PHASE` | Re-run from this phase. See [Writing tests](openhtf-authoring-guide.md#8-sweeps-and-resume). |
| `-v` | Also stream the rack's INFO lines. |

Prompts are answered in the terminal, or in the app when there is none. Exit codes:
`0` pass, `1` fail, `2` error, `3` aborted; a link to the run prints. Ctrl-C acts
like `guppi abort`: the phase's `finally` runs; after 10 s stuck, the rig is de-energized.

## Dashboards and data views as files

Dashboards (`dashboards/*.json`), data views (`data-views/*.json`), docs
(`docs/*.md`) and tests (`tests/*.py`) are files: pull, edit, push.

| Command | What it does |
| --- | --- |
| `guppi ls [prefix] [--refs FILE]` | List files. `--refs`: docs and folders that use a file. |
| `guppi cat <path>` / `guppi rm <path>` | Print or delete a file. |
| `guppi put <local\|-> [path] [--check]` | Upload one file. |
| `guppi pull [dir]` | Download the workspace. |
| `guppi push [dir] [--check] [--force] [--no-validate] [--no-lint]` | Upload changed files. `--force` overwrites app edits made since you pulled. |
| `guppi preview <file\|-\|path> [--png] [-o out.png] [--live \| --values FILE]` | Draw a dashboard's layout. `--png` needs `pip install 'guppi-cli[preview]'` (not Linux ARM). `--live`: the rig's values; `--values`: JSON like `{"psu1.1.output": true}`. |
| `guppi image <file>` | Store an image for a doc; prints its markdown. |

```
guppi pull ws && guppi push ws --check && guppi push ws
```

`--check` validates shape, signal bindings and design rules without uploading
(exits 1 on an error). A broken shape blocks the push; design-rule findings only
warn. `--no-validate` skips shape, `--no-lint` design rules. `--org O` picks a
cloud org (default: your rig's). An API key skips `tests/`. Schemas:
`/schemas/dashboard`, `/schemas/data-view`.

### Boards (KiCad PCBs)

`guppi board nets|net|part|between|ls|share|unshare|map|ask|asks` query a
`.kicad_pcb` and ask for probes. See [Query from the terminal](pcb.md#query-from-the-terminal).

## AI apps

Terminal AI apps (Claude Code, Codex, Gemini CLI, Cursor) use the CLI as you
after `guppi login`, labelled as an AI's. For another app, set `GUPPI_AGENT=<name>`.
Codex blocks the network: approve its first `guppi` call outside the sandbox, or
set `network_access = true` under `[sandbox_workspace_write]` in `~/.codex/config.toml`.

ChatGPT, claude.ai and Claude Desktop use the hosted connector, which reaches
only Guppi Cloud rigs (`guppi control cloud` moves one there):

1. Add `https://mcp.guppidev.com/mcp` as a custom connector.
2. Sign in and choose what it may do, on which bench, for up to 90 days.
3. To let it run tests or touch instruments: `guppi control allow --agents` on the bench.

It asks before moving hardware and can never send SCPI or clear safety limits.

`guppi skills install [--dir DIR]` copies Guppi's skills into `~/.claude/skills`;
`skills ls` lists, `skills update` refreshes.

## Keys

Keys that act as you are listed here and in Settings › Keys & AI apps.

| Command | What it does |
| --- | --- |
| `guppi keys ls` | Kind, scopes, bench, end date, last use. |
| `guppi keys activity <id>` | What a key changed or commanded. |
| `guppi keys delete <id>` | End a key now. |
| `guppi keys create --name N --scope read[,write] [--rig R \| --org O] [--days N]` | A key for a script. `read` reads everything; `write` also edits pages, docs and folders. `--days`: default 30, max 90. The token prints once; pass it as `GUPPI_TOKEN`. |

Keys can't touch instruments, send SCPI, manage keys or run `guppi migrate`.

## Bench box

Where the hub or rack is installed.

| Command | What it does |
| --- | --- |
| `guppi up [--no-split]` | Start hub and rack. See [Running the bench](install.md#running-the-bench). |
| `guppi hub`, `guppi rack` | Start one alone. |
| `guppi rack unlink [--force] [--new-id]` | Unlink from the hub (history stays); `--new-id` starts over as a new rig. |
| `guppi uninstall [-y]` | Remove hub and rack. Data kept unless `GUPPI_PURGE_DATA=1`. |
| `guppi migrate [--since DATE] [--org O] [--include-artifacts] [--dry-run]` | Copy local history to Guppi Cloud; `--include-artifacts` adds captures. Needs `guppi login`, not pairing; re-runs resume; `--org` applies only to a rig the cloud hasn't seen. |
| `guppi unpair [RIG] [--yes]` | Remove the rig from your account. History is kept. |

### Rig configuration (on the rack box)

| Command | What it does |
| --- | --- |
| `guppi rack config check [--no-scan]` | Validate `~/.guppi/rig_config.yml`; `--no-scan` skips probing hardware. |
| `guppi rack devices` | Devices declared in the config. |
| `guppi rack devices scan` | Discovered hardware with stable paths. Writes nothing. |
| `guppi rack deps install <extra>`, `deps list` | Install or list drivers' optional dependencies. |

Add and edit instruments in the app under **Devices**. See [Configuring your rig](rig-config.md).

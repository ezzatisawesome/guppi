# MCP tools

These are the tools an AI app (claude.ai, ChatGPT, Claude Desktop) gets when you
add Guppi's hosted connector, `https://mcp.guppidev.com/mcp`. Read this page to
know what you can ask it for. To set it up, see [Connect an AI app](cli.md#connect-an-ai-app).

## What it may do

Each tool has a kind:

| Kind | What it may do |
| --- | --- |
| looks | Reads only; changes nothing. |
| edits | Adds or changes files (pages, docs, tests), notes, folders, tracked boards and run names. |
| deletes | Deletes something, or moves it to the Trash. |
| hardware | Runs tests, changes settings and switches outputs. Only when you allowed it while connecting, and after `guppi control allow --agents` on the rig's box. |

It asks before moving hardware. It can never send SCPI or clear safety limits.

## What to ask

You ask in plain words; the app picks the tools. For example:

| You ask | It might use |
| --- | --- |
| "What's wrong with Condor?" | `doctor` |
| "Show psu1's voltage over the last 2 hours" | `catalog`, then `query_history` |
| "Run check_rail on SN-0042" | `start_test`, then `wait_test` |
| "Set the scope to 0.5 V/div" | `device_settings`, then `set_setting` |
| "Why did last night's run fail?" | `list_runs`, `get_run`, `run_log` |
| "Make a dashboard for psu1" | `catalog`, `check_page`, `write_file` |
| "Where do I probe 3V3 on this board?" | `board_net` |

Every tool but `list_rigs` takes an optional rig; without one it uses your default or only rig.

<!-- gen:mcp-tools -->
## See the rig and what it has

| Tool | Kind | What it does |
| --- | --- | --- |
| `list_rigs` | looks | The rigs this account can reach: id, label, org, online, health, and which is the default. |
| `doctor` | looks | What's wrong with the rig in one read: safety trips, offs that didn't go through, devices down or flapping, outputs left on. |
| `catalog` | looks | Everything a rig can read and do: every signal (a reading, like psu1.1.voltage) and command (like psu1.1.set_voltage), with its real path, unit and label. |
| `read_now` | looks | The current value of each signal path, read live, with its unit; `missing` lists paths that gave no value. |
| `device_settings` | looks | Every setting and command one instrument has, including the groups the catalog leaves out (a scope's trigger, math, decode…): kind, unit, options, min/max, whether it turns something on, and (for mode-dependent settings) the order to set them in. |
| `driver_docs` | looks | A connected instrument's driver: every method a test script can call on its plug, with signatures and docs. |

## Look back at readings

| Tool | Kind | What it does |
| --- | --- | --- |
| `query_history` | looks | Stored readings for signals over a time window. |
| `keep_readings` | hardware | Start (or with `keep` false, stop) storing readings by path, on top of what each device stores already: scope1.1.vavg, daq1.101.reading. |
| `list_recordings` | looks | The rig's recordings (named stretches of its timeline; a test run makes one), newest first. |
| `list_artifacts` | looks | Captured scope waveforms, screenshots and files, newest first, or one `run`'s: id, run, phase, signal, samples, sample rate. |

## Change an instrument

| Tool | Kind | What it does |
| --- | --- | --- |
| `set_setting` | hardware | Change one instrument setting now, by its path (from device_settings): scope1.1.scale 0.5, psu1.1.voltage_setpoint 5, awg1.1.frequency 1000. |
| `send_command` | hardware | Run one instrument command by its path (from catalog): scope1.arm, psu1.1.set_output {"enabled": false}, scope1.capture_waveform {"channel": 2}. |

## Run a test

| Tool | Kind | What it does |
| --- | --- | --- |
| `list_tests` | looks | Every saved test (runs 0 if it never ran): its key, name, runs, last result, and the folders it's filed in (`folder` keeps those in one). |
| `check_test` | looks | Check a test script without saving it: syntax, OpenHTF decorators, the one module-level htf.Test, and (against the rig) every plug id, signal path and command it names. |
| `start_test` | hardware | Run a saved test (tests/<name>.py, by name) on the rig. |
| `wait_test` | looks | Wait up to `timeout_s` (at most 50 s: call again to keep waiting) for a run to finish or stop at a prompt, then say where it is: status, each phase with its measurements, and `waiting_for` (prompts to answer). |
| `answer_prompt` | hardware | Answer a prompt a running test waits on (from wait_test's `waiting_for`): "ok" for a confirm, "done" for an action, the value for an input. |
| `stop_test` | hardware | Stop the test running on the rig: its teardown runs, then every output goes off. |

## Look at runs

| Tool | Kind | What it does |
| --- | --- | --- |
| `list_runs` | looks | Past test runs, newest first: execution_id, name, status (pass/fail/error/aborted), started_at, dut_serial, tags. |
| `get_run` | looks | One run in full: phases, each measurement with value, units, limits and outcome, parameters, serial, tags and error. |
| `run_log` | looks | A run's last N log lines (time, level, message, source: test, rack or instrument). |
| `label_run` | edits | Give a run a `title` ("" goes back to its own name) and/or add and remove tags. |

## Track boards and notes

| Tool | Kind | What it does |
| --- | --- | --- |
| `list_serials` | looks | The rows a doc's table shows: boards by serial with each test's latest result, typed details and open defects. |
| `show_serial` | looks | One board (or row): its details, its notes (reworks, defects) and its runs, newest first. |
| `add_serials` | edits | Add boards before they have run, or rows to a list (`of` "list:<name>"). |
| `set_serial` | edits | Fill details on a board or row ({detail: value}; null clears one). |
| `note_serial` | edits | Write a note on a board or row: what was reworked, a defect seen. |
| `list_notes` | looks | Notes pinned to the rig's timeline, oldest first (`run`: those in that run's window). |
| `add_note` | edits | Pin a note to the rig's timeline at `t` (ISO, "now", or a span ago like "15m"; default now): what was seen, changed, or decided. |
| `edit_note` | edits | Change a note's text and/or move it to `t` (ISO, "now", or a span ago like "15m"). |
| `delete_note` | deletes | Delete a note from the timeline. |

## Build pages and files

| Tool | Kind | What it does |
| --- | --- | --- |
| `list_files` | looks | Workspace files: dashboards/*.json, data-views/*.json, docs/*.md (procedures, SOPs, reports), tests/*.py (test scripts) and projects/ (the folder tree). |
| `read_file` | looks | A workspace file's contents (a page's JSON, a doc's markdown, a test's Python). |
| `check_page` | looks | Check a dashboard or data view without saving it: its shape, every signal it binds against the rig's catalog, and the design rules. |
| `preview_dashboard` | looks | Draw a dashboard the way the app lays it out, as a PNG (or a text wireframe where the drawing engine isn't installed): a saved one by `path`, or `content` before saving. |
| `write_file` | edits | Create or replace one workspace file: a dashboard (dashboards/<Name>.json), a data view (data-views/<name>.json), a doc (docs/<name>.md: an SOP, a test plan, a report), or a test script (tests/<name>.py). |
| `delete_file` | deletes | Delete one workspace file. |
| `file_refs` | looks | What in the workspace uses a page: docs whose plots show it and folders that list it. |
| `open_link` | looks | A link that opens one thing in the Guppi app, to give the person: a page (dashboards/…, data-views/…, docs/…), a folder ("Rev C/Power"), a PCB item (with `net`: opened on that net, selected, the crosshair on its probe point), or a run (its execution_id). |

## Sort pages and tests into folders

| Tool | Kind | What it does |
| --- | --- | --- |
| `list_folders` | looks | Your folders (the Folders panel), with how many tests, pages and folders each holds. |
| `folder_contents` | looks | What one folder holds: its pages (dashboards, data views, docs), tests, PCBs and sub-folders. |
| `new_folder` | edits | Make a folder: "Rev C bring-up" makes a top-level folder, "Rev C bring-up/Power" a folder inside it. |
| `rename_folder` | edits | Rename a folder, top-level or not. |
| `move_folder` | edits | Move a folder into another folder under the same top-level folder. |
| `trash_folder` | deletes | Move a folder to the Trash (restorable in the app). |
| `file_in_folder` | edits | File something in a folder, so it shows there in the Folders panel: a page (its path: dashboards/…, data-views/…, docs/…; a page can sit in several folders), a test (its name, like soak, or tests/soak.py; its runs follow it) or a recording (its id; folder "" for Unfiled). |
| `unfile_page` | edits | Take a page out of a folder (the page itself stays). |
| `set_test_view` | edits | The data view (data-views/<name>.json) a test's runs open in; none for the default. |

## Find things on a PCB

| Tool | Kind | What it does |
| --- | --- | --- |
| `list_pcbs` | looks | The PCB items in the Folders panel: name, folder, board file, whether its board is shared (its nets can be asked by name), the nets it shows, and open probe requests. |
| `board_nets` | looks | A board's nets: for each, its pin count, where to probe it (pad or via, side, x/y mm from the board origin) and the nearest ground pin. |
| `board_net` | looks | One net: every pin it touches (REF.PAD), where to probe it, and the nearest ground. |
| `board_part` | looks | One part (U3, R12): value, footprint, side, position, and the net on each pin. |
| `board_between` | looks | The parts with a pin on both nets (what connects them), and which pins. |
| `map_net` | edits | Say which rig signal reads a net on a PCB item (scope1.2.vavg): the PCB then shows the live value beside the net. |
| `ask_probe` | edits | Ask the person at the bench to put a probe on a net: the PCB item highlights the net and the point (`at`: REF.PAD like TP1.1, default the board's best contact) with `note` (why, what to expect) until they click Done or Skip. |
| `wait_probe` | looks | Wait up to `timeout_s` (at most 50 s: call again to keep waiting) for a probe request to be answered; once Done, `value` is its signal's reading. |
| `probe_requests` | looks | A PCB item's probe requests and whether each is answered. |

## Other tools

| Tool | Kind | What it does |
| --- | --- | --- |
| `test_outline` | looks | A saved test's steps in order (its subtests as sections) and the limit each check must meet, read from its text without running it, as the app shows a test that hasn't run. |
<!-- /gen:mcp-tools -->

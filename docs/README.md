# Guppi docs

## Start here

- [Get started](getting-started.md): install, connect an instrument, watch it, control it, test it

## 1. Connect

- [Add an instrument](add-instruments.md): scan, add by model, identical units
- [Bring anything into Guppi](scripts.md): your board, a sensor, any Python code, as live readings and buttons
- [Write a driver](drivers.md): when Guppi should find, connect and switch it off for you
- [Configure your rig](rig-config.md): `rig_config.yml`, discovery, safety limits
- [Example: switch motor power and read motor temperatures](daq.md): a relay and thermocouples on a DAQ
- [Example: read a pressure sensor](example-pressure-sensor.md): a voltage sensor, in psi, with an alarm
- [Example: your board over USB serial](example-board-serial.md): its readings and a Reset button

## 2. Telemetry

- [Data views](telemetry.md): plot live readings, Record, look back, runs, your phone
- [Upload data files](uploading-data.md): readings recorded somewhere else

## 3. Control

- [Dashboards](control.md): readouts, setpoints, switches and buttons; who's in control
- [Piping and electrical diagrams](pid.md): P&IDs and electrical one-lines with live parts
- [Buttons and sequences](sequences.md): a button that runs a few steps
- [Control the rig with Python](python.md): read, set, run tests and save data from a script

## 4. Test

- [Write a test](openhtf-authoring-guide.md): [the loop](openhtf-authoring-guide.md#the-loop), have an AI agent write one, limits, prompts, safety
- [Run a test](how-a-test-runs.md): run, watch, read the verdict, find and compare runs
- [Check every board](check-every-board.md): scan a serial, run, pass or fail, every board in a table

## 5. Docs, tables, PCBs

- [Docs](docs-pages.md): reports, procedures and notes with live plots of your runs
- [Tables](tables.md): track DUTs, serials, anything
- [PCB viewer](pcb.md): your KiCad board with probe points and live readings
- [Folders](folders.md): keep related dashboards, data views, docs and tests together
- [Teams and Guppi Cloud](teams-and-cloud.md): sign up, invite, what you can share

## Go further

- [Install](install.md): every platform, two-machine rigs, updates
- [CLI, HTTP, SQL](programmatic-access.md): from your own tools; data formats
- [Direct data access](data-access.md): query with psql or pandas

## Reference

- [Dashboard blocks](dashboards.md): every block, formulas, the file format
- [CLI](cli.md): every `guppi` command, including [AI apps](cli.md#connect-an-ai-app)
- [Supported instruments](instruments.md): every built-in driver
- [Python API](python-api.md): `guppi` in tests, `guppi-py` in scripts
- [MCP tools](mcp-tools.md): what AI assistants can do on a rig
- [Concepts](concepts.md): rig, hub, rack, signal, run and the rest

## Help

- [Troubleshooting](troubleshooting.md): symptoms and fixes
- [Architecture](architecture.md): how the pieces connect

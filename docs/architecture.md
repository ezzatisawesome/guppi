# Architecture

A rig on one computer runs five processes. No cloud or account needed.

![The rack drives the instruments and publishes over NATS (TCP 4222); the hub serves the app and API on 8000 and stores runs and history in Postgres; browsers get live data over WebSocket 9222 and history from the read API on 3010](images/architecture.svg)

| Process | Does | Listens on |
|---|---|---|
| Hub | serves the app, stores telemetry, relays commands, pairs rigs | `:8000` |
| NATS | carries live telemetry and commands | `:4222` (rack), `:9222` (browser WebSocket) |
| Postgres | your history, queryable with [SQL](data-access.md) | `:5432` on Linux, `127.0.0.1:55432` on Mac and Windows |
| Read API (PostgREST) | browsers read history through a read-only role | `:3010` |
| Rack | talks to instruments; dials out to NATS and the hub | `127.0.0.1:8080` (health), `127.0.0.1:8081` ([scripts](scripts.md)) |

Guppi Cloud is an optional hub: remote access, team sharing, share links.

- Anyone on the LAN can view. Changes go through the hub.
- The hub signs every command; the rack rejects unsigned, replayed or stale
  ones. Update hub and rack together.
- The rack accepts no connections from the network: its two ports are on
  `127.0.0.1` (`RACK_HOST` and `GUPPI_SCRIPTS_HOST` change that).
- The rig id lives in `~/.guppi/identity.json`, so history survives
  reinstalls.
- Captures are stored in the data folder's `artifacts/` ([paths](install.md#where-files-live)).
  Telemetry is kept until you prune it in the Storage tab.
- Switch hubs with `guppi control cloud` or `guppi control local`. A remote hub
  can only view until you run `guppi control allow` on the rig's box.
- AI apps connect through the CLI or `https://mcp.guppidev.com/mcp`. See
  [AI apps](cli.md#connect-an-ai-app) and [MCP tools](mcp-tools.md).

## Environment variables

| Variable | Read by | Meaning |
|---|---|---|
| `GUPPI_HUB` | CLI | Hub to talk to, as `--hub` takes it. |
| `GUPPI_TOKEN` | CLI | Login token or API key (`gk_…`), as `--token`. |
| `GUPPI_RIG` | CLI | Default rig (name or id) for `--rig`. |
| `GUPPI_AGENT` | CLI | Name of the AI app running the CLI; what it does is labelled with it. |
| `GUPPI_CLOUD_HUB` | CLI | Guppi Cloud's URL (default `https://guppi-agent.fly.dev`). |
| `GUPPI_APP_URL` | CLI | Where the links the CLI prints open. |
| `GUPPI_ALLOW_INSECURE_HTTP` | CLI | `1`: send a password or token over plain `http` to another box. Only on an isolated LAN. |
| `GUPPI_FORCE_BROWSER` | CLI | Open a browser for `guppi login` even over SSH. |
| `GUPPI_UP_SPLIT` | CLI | `0`: `guppi up` prints one interleaved log, as `--no-split`. |
| `GUPPI_LOCAL_DSN` | CLI | Local Postgres for `guppi migrate`, as `--local-dsn`. |
| `GUPPI_HOME_DIR` | CLI, rack | Guppi's folder (default `~/.guppi`). |
| `GUPPI_AGENT_URL` | CLI, rack, installer | The hub the rack on this box follows. |
| `GUPPI_RIG_ID` | rack | Rig id, over the config's `id`. |
| `RIG_CONFIG_PATH` | rack | Rig config file (default `~/.guppi/rig_config.yml`). |
| `RACK_HOST`, `RACK_PORT` | rack | Health endpoint (default `127.0.0.1:8080`). |
| `GUPPI_SCRIPTS_HOST`, `GUPPI_SCRIPTS_PORT` | rack | Where scripts connect (default `127.0.0.1:8081`). |
| `GUPPI_DRIVER_PATH` | rack | More [driver](drivers.md) files or folders, `:`-separated. |
| `GUPPI_TRANSCRIPTS`, `GUPPI_TRANSCRIPTS_MODE` | rack | Folder to record redacted instrument exchanges in; mode `shapes` (default, distinct reply shapes) or `full`. |
| `GUPPI_LOG_FILE` | rack | Rack log (default `~/.guppi/logs/rack.log`). |
| `GUPPI_VERBOSE` | rack | `1`: verbose logging, as `guppi rack -v`. |
| `GUPPI_NO_CLI_LINK` | rack | `1`: don't hand the rack's link to this box's signed-in CLI. |
| `GUPPI_WORKSPACE_PATH` | rack | Local workspace folder (default `~/guppi-workspace`). |
| `GUPPI_PICOSDK_DIR` | rack | Folder holding the PicoSDK libraries. |
| `GUPPI_NAME` | guppi-py | The script's device id (default: its file name). |
| `GUPPI_HOST`, `GUPPI_PORT` | guppi-py | The rack to reach (default `127.0.0.1:8081`). |
| `GUPPI_DISABLE` | guppi-py | `1`: the script runs without connecting. |
| `GUPPI_REF` | installer | Release to install (a tag like `v0.32.0`). |
| `GUPPI_RACK_EXTRAS` | installer | Driver extras to install, comma-separated (`daq,labjack`). |
| `GUPPI_PURGE_DATA` | uninstall | `1`: also delete the database and the rig's data. |

# CLI, HTTP, SQL

Read history, live values and runs from your own scripts and tools.

## Pick a way in

| Way in | Where | Can | Can't |
|---|---|---|---|
| CLI with `--json` | Anywhere the CLI runs | Everything: history, live values, settings, runs, pages | — |
| Hub HTTP API | Local hub (`http://<hub>:8000/docs`) or Guppi Cloud (`https://guppi-agent.fly.dev/docs`) | Read history, runs and pages; write pages with a `write` key | Change settings or run tests with an API key (a local hub needs no key, and a signed-in CLI login can) |
| SQL / PostgREST | Local hub only, port 3010 | Read every table ([Direct data access](data-access.md)) | Write |
| MCP connector | claude.ai, ChatGPT, Claude Desktop; Guppi Cloud rigs only | Read, build dashboards and docs, run tests once allowed ([AI apps](cli.md#connect-an-ai-app)) | Send SCPI, clear safety limits |
| Python: `guppi.connect()` | Any computer that reaches the rig | Read, set, send commands, run tests, pull history ([Control the rig with Python](python.md)) | Manage pages, keys or folders (use the CLI) |
| `guppi-py` as a device | The rig's box | Your own program as an instrument ([Bring anything into Guppi](scripts.md)) | — |

A local hub needs no key. Guppi Cloud needs an API key: create one with
`guppi keys create --name my-script --scope read` and pass it as
`Authorization: Bearer gk_…` ([Keys](cli.md#create-an-api-key)). The recipes below read
it from `GUPPI_TOKEN`: `export GUPPI_TOKEN=gk_…`.

Guppi Cloud's app is `app.guppidev.com`; its API is `https://guppi-agent.fly.dev`.

## Pull history into pandas

```python
import io
import subprocess

import pandas as pd

out = subprocess.run(
    ["guppi", "query", "psu1.1.voltage", "--since", "2h", "--format", "csv"],
    check=True, capture_output=True, text=True,
).stdout
df = pd.read_csv(io.StringIO(out), parse_dates=["time"])
```

For one run's window, replace `--since 2h` with `--run <run id>`. For a fixed
span, `--since 2026-12-18T00:00 --until 2026-12-19T00:00`, or ago:
`--since 2d --until 1d` ([`guppi query`](cli.md#read-history-and-captures)).

## Read a live value and change a setting

```python
import json
import subprocess

def guppi(*args):
    out = subprocess.run(["guppi", "--json", *args], check=True, capture_output=True, text=True).stdout
    return json.loads(out)

entries = guppi("catalog", "psu1.1.voltage", "--values")
volts = next(e["value"] for e in entries if e["path"] == "psu1.1.voltage")
guppi("set", "psu1.1.current", "1.0")
```

If the hub runs on the rig's own box, `set` works now. If it's elsewhere
(Guppi Cloud, or a hub on another machine), run `guppi control allow` on the
rig's box first.

## Call the HTTP API with a key

Use the key from above in `GUPPI_TOKEN` (`--scope read,write` if the script
writes pages). `guppi keys create` prints the token once.

```python
import os

import requests

HUB = "https://guppi-agent.fly.dev"   # or http://bench.local:8000
RIG = "rig-bedf7ff7"                  # from guppi rigs --json
r = requests.get(
    f"{HUB}/rigs/{RIG}/history",
    params=[("path", "psu1.1.voltage"),
            ("start", "2026-12-19T00:00:00Z"), ("end", "2026-12-19T01:00:00Z")],
    headers={"Authorization": f"Bearer {os.environ['GUPPI_TOKEN']}"},
)
rows = r.json()["rows"]
```

Every route is listed at `/docs` on the hub.

## Data formats

### History (`guppi query`)

| Column | Means |
|---|---|
| `path` | Signal path |
| `time`, `t` | ISO time, epoch seconds |
| `value` | Bucket mean (rolled up), or the sample (`--buckets raw`) |
| `v_min`, `v_max` | Exact min and max in the bucket; use these for peaks |
| `unit` | Unit |

Rolled up by default (2,000 buckets, at most 20,000). `--buckets raw` returns
up to 100,000 samples, with no `v_min`/`v_max`, and warns on stderr when cut
short. Text and log channels are never rolled up.

### Run results

`guppi runs <id> --json` returns the run with `result_json`:

```json
{"status": "fail", "phases": [{"name": "check_rail", "status": "fail",
  "measurements": [{"name": "vout", "value": 5.21, "units": "V",
    "limits": {"low": 4.9, "high": 5.1}, "outcome": "FAIL", "t_ms": 1766102400000}]}]}
```

`guppi runs <id> --bundle` writes `run.json`, `measurements.csv`, `run.log`
and `scope/`.

### Log lines

Each row of `system.log` or `<device>.log` holds one JSON line:

```json
{"level": "WARNING", "src": "instrument", "device": "psu1", "logger": "devices.psu.bk9130", "msg": "CRC mismatch, retrying"}
```

`src` is `test`, `rack` or `instrument`.

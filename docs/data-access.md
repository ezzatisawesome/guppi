# Direct data access

Query your bench's Postgres directly, read-only. For most work the
[CLI](cli.md#data) is shorter and also works against Guppi Cloud:

```
guppi query psu1.1.voltage 'test.ch*' --since 12h --format csv
```

## On the bench

```
psql -U guppi -h /var/run/postgresql guppi
```

No password is needed on the local socket. On a Mac or Windows hub, use the
`DATABASE_URL` in the hub's `etc/hub.env`.

| Table | Contents |
|---|---|
| `telemetry_points` | **Start here.** One row per sample: `recorded_at`, `value`, `text_value`, `path`, `unit`, `rig_id`, `device_id` |
| `telemetry` | packed frames behind `telemetry_points`, keyed by `channel_id` |
| `telemetry_channels` | one row per signal: `channel_id`, `rig_id`, `device_id`, `path`, `unit` |
| `test_executions` | test runs with `status` and `result_json` |
| `run_tags` | run tags, keyed `exec:<execution_id>` or `rec:…` (a recording) |
| `recordings` | named recordings: `name`, `started_at`, `ended_at` |
| `run_shares` | share links: `token`, `view_json`, `window_from`, `window_to`, `revoked_at` |
| `rig_notes` | timeline notes: `rig_id`, `t`, `text`, `source` |
| `rig_offline_periods` | `offline_from`, `offline_to` per rig |
| `artifacts` | captured waveforms and images; files at `storage_path` under the [artifacts folder](install.md#where-files-live) |
| `rigs` | paired rigs |

Filter deleted rows with `deleted_at IS NULL`. Where people edited a run or
recording, the app shows the edit over the fact, for example
`COALESCE(status_edit, status)` or `COALESCE(started_at_edit, started_at)`.
Query raw samples, never the `telemetry_rollup_*` summary tables.

## From another machine

PostgREST serves read-only JSON on port 3010, up to 10,000 rows per request.
Load it into pandas:

```python
import pandas as pd
df = pd.read_json(
    "http://bench.local:3010/telemetry_points"
    "?path=eq.psu1.1.voltage&order=recorded_at.desc&limit=10000"
)
```

For SQL over the network, set `listen_addresses` in `postgresql.conf` and add
a rule to `pg_hba.conf`. Postgres listens only on the local socket by default.

Read a waveform artifact (`encoding = 'f32'`) as little-endian float32:

```python
numpy.fromfile("/var/lib/guppi/artifacts/" + storage_path, dtype="<f4")  # Linux path; Mac/Windows: Install › Where files live
```

## Writes

Don't insert or update rows; the hub owns writes. Deleting old telemetry rows
is fine and is how you reclaim space. The **Storage** tab does the same.

## Next steps

- [CLI reference](cli.md#data): query, bundle runs, save captures, rename signals.
- [Uploading data files](uploading-data.md): bring outside data into a rig.

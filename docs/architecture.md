# Architecture

A bench runs five processes on one machine. No cloud or account needed.

```
instruments ◀── rack ──TCP :4222──▶ NATS ◀────▶ hub :8000 ──▶ Postgres
                                     ▲            ▲              ▲
                            WS :9222 │       HTTP │  read API :3010
                                     └────── browser ────────────┘
```

| Piece | Does |
|---|---|
| Hub (`:8000`) | serves the app, stores telemetry, relays commands, pairs rigs |
| NATS (`:4222`, `:9222`) | carries live telemetry and commands |
| Rack | talks to instruments; dials out to the hub, never accepts connections |
| Postgres | your history, queryable with [SQL](data-access.md) |
| Read API (`:3010`) | browsers read history through a read-only role |
| Cloud | an optional hub: remote access, team sharing, share links |

- Anyone on the LAN can view. Changes go through the hub.
- The hub signs every command; the rack rejects unsigned, replayed or stale
  ones. Update hub and rack together.
- The rig id lives in `~/.guppi/identity.json`, so history survives
  reinstalls.
- Captures are stored in the data folder's `artifacts/` ([paths](install.md#where-files-live)).
  Telemetry is kept until you prune it in the Storage tab.
- Switch hubs with `guppi control cloud` or `guppi control local`. A remote hub
  can only view until you run `guppi control allow` on the bench.
- [Scripts](scripts.md) connect to the rack on `127.0.0.1:8081`.
- AI apps connect through the CLI or `https://mcp.guppidev.com/mcp`. See
  [AI apps](cli.md#ai-apps).

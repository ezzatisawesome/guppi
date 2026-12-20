# Uploading data files

Upload a logger file, scope export or spreadsheet into a rig's history, on a
local hub or Guppi Cloud. It then [plots](telemetry.md#make-a-data-view) and queries like rack data.

## Upload a file

```
guppi upload run3.csv --dry-run    # preview what the hub will read
guppi upload run3.csv
```

It goes into the rig the CLI uses (the only one, or the one picked in
`guppi rigs`); `--rig ID` names another. Each column becomes a signal such as `run3.voltage`; `--device` replaces the
file-name prefix. `--recording` also adds a recording, a named span on the
rig's timeline (`--name` names it). A file stores whole or not at all; re-uploading the same bytes does
nothing. To undo:

```
guppi uploads
guppi uploads rm 3f2a91c0     # an id prefix is enough
```

Deleting is refused if another upload wrote the same signals over overlapping
times. In the app, drag a file anywhere or use **Upload data** on the rig. The
dialog previews it and makes a recording by default. A time written with no zone is read in
your computer's time zone there too; check the preview's times against a
known event before you upload.

## Workbooks and archives

A workbook (`.xlsx`, `.xlsm`) makes one upload per sheet; an archive (`.zip`,
`.tar.gz`, `.csv.gz`) one per file. Re-sending a grown archive stores only new
files.

Each file's name is its prefix: `09.csv` gives `09.voltage`. Pick one with
`--member 09.csv` or `--member 'Pack A'`. Non-data files are skipped and
listed. Limits: 512 MB unpacked, 256 files or sheets, no nested archives.

## What it reads

The hub detects the delimiter, decimal mark (`1,25`), header rows, units
(`Voltage (V)`, `[A]`, a units row, `12.5V` cells), layout, time column
(`Date` + `Time` are joined), time format and encoding. If `--dry-run` shows a
wrong guess, override it:

```text
--delimiter ';'  --decimal ,  --skip-rows 12  --unit Druck=hPa  --layout long
--time-column Stamp  --time-format epoch_ms  --encoding latin-1  --format csv
```

### Times

| Written as | `--time-format` | Notes |
|---|---|---|
| `2026-10-26 14:30:00` | `iso` | no zone means this computer's; `--tz Europe/Berlin` |
| `1761489000` | `epoch_s`, `_ms`, `_us`, `_ns` | unit picked by size |
| `0.001` since start | `elapsed_s`, `_ms`, `_us` | needs `--start 2026-10-26T14:30:00` |
| `00:01:02.5` | `elapsed_clock` | needs `--start` |
| `Mon, 26 Oct 2026 14:30:00 GMT` | `rfc2822` | |
| `45589.6041` | `excel` | never guessed |
| `10/26/2026 2:30 PM` | detected | slash dates are month-first unless the day exceeds 12 |
| anything else | a strptime pattern | `--time-format '%d-%m-%Y %Hh%M'` |

### Layouts

**Wide** files have a column per signal. **Long** files have a row per sample,
with the signal in `path`, `signal`, `channel`, `name` or `tag`, the value in
`value`, and an optional `unit`. `guppi query --format csv` writes long files,
so an export uploads into another rig as `export.psu1.1.voltage`.

```csv
path,time,value,unit
psu1.1.voltage,2026-10-26T14:30:00Z,12.01,V
```

### Values

A column of words is a text signal. Hex, `4.7k` and unreadable cells such as
`OVL` are skipped and counted, as are rows with an unreadable time.

If a column has the same name as one of the rig's signals, only times where
the rig stored nothing are written. Use `--device` to keep it separate. Appending to an earlier upload's
signals is fine. One upload holds up to 5,000 signals and 512 MB.

## Upload over HTTP

POST the file as the body. Options are query parameters (`skip_rows`,
`dry_run`, …); `tz` defaults to UTC here:

```
curl -X POST "http://bench.local:8000/rigs/<rig>/uploads?filename=run3.csv&tz=Europe/Berlin" \
     --data-binary @run3.csv
```

An archive returns `{"status": "archive", "uploads": [...], "skipped": [...]}`,
each upload with its own `status`: `uploaded`, `duplicate` or `error`. `GET`
lists uploads; `DELETE /rigs/<rig>/uploads/<id>` removes one.

A local hub needs no sign-in. Guppi Cloud needs `guppi login`, or a bench linked
to it; API keys can't upload.

## Next steps

- [Direct data access](data-access.md): query what you uploaded.
- [Data views](telemetry.md): plot it.

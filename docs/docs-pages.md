# Docs

A doc is a test report: one question, its answer, and live plots as evidence.
It's a markdown file, `docs/<name>.md`, in your rig workspace. Choose
**New ▸ Doc**, then type in it. The first `# ` heading is its name.

## Write in the app

Type `/` to insert:

| Item | Inserts |
|---|---|
| Plot | a live data view |
| Run | a run link with its result |
| Test step | a checklist item that ticks itself once the test passes |
| Checklist | `- [ ]` items |
| Panel | a titled note, tip, warning or question |
| Equation | LaTeX |
| Image | a picture (or paste one) |
| Table | boards, runs or your own rows ([Tables](tables.md)) |
| Columns | blocks side by side |

A pasted run URL becomes a run link. Click a ◆ on a plot to open the capture.
**Play** draws a plot's traces, stopping at each labelled marker.

**Copy doc** (or ⌘C on a selection) copies for Google Docs, Confluence, email
or markdown. Plots paste back into a doc as plots.

## Layout

| To | Do |
|---|---|
| Make a block wider or narrower | Drag the grip at its side. It snaps to marked stops. |
| Move a block | Drag the handle at its top left above or below another block. A block inside a column has its own handle, to drag it back out. |
| Make columns | Drop a block on another's side, click **+** beside a block, or type `/columns`. |
| Move the split | Drag the grip between two columns. |

In the file, a layout is comments around ordinary markdown:

```markdown
<!-- layout width=1100 columns=60/40 -->

The load step fails after the second rework.

<!-- column -->

…the second column's blocks…

<!-- end layout -->
```

`width` is in px; left out, the block keeps the text width. `columns` is the
shares (`60/40`) or a count of equal columns (`3`), up to 6.

## Write the file

````markdown
# Does the encapsulant cost us efficiency?

Encapsulation costs 2.1% Pmax ([bare](run:4f1c09a2), [encapsulated](run:7b20e611)).

```guppi
view: data-views/iv-compare.json
run: exec:4f1c09a2
from: 2026-11-12T14:06:00Z
to: 2026-11-12T14:06:48Z
panels: [Output 1]
caption: Fig. 1. Mean IV curve per group.
```

- [ ] Re-sweep after damp heat ([iv sweep](test:iv_sweep))

> [!WARNING] One encapsulant batch only
> Repeat with batch B before sign-off.
````

- A plot needs `view`. Set `from`/`to`, or it shows the view's saved
  windows. `run`, `rig` (the run's rig), `panels` and `signals` narrow it.
- `run:<execution id>` links a run. `test:<script name>` in a checklist item
  makes a test step.
- Panels use `> [!KIND] title`: `NOTE`, `TIP`, `IMPORTANT`, `WARNING`,
  `CAUTION`, `QUESTION`.
- `$…$` and `$$…$$` are LaTeX.
- `guppi image scope.png` stores a picture and prints its markdown. Local
  paths don't show.

Edit with `guppi pull`, `guppi push --check`, `guppi push`. The check flags
missing views, bad windows, empty links and unstored images.
`guppi ls --refs data-views/<name>.json` lists docs that use a view; renaming
the view updates them.

The `guppi-docs` skill writes reports from your runs
([pages as code](dashboards.md#build-pages-as-code)).

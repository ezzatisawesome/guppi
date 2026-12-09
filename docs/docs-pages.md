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

A pasted run URL becomes a run link. Click a ◆ on a plot to open the capture.
**Play** draws a plot's traces, stopping at each labelled marker.

**Copy doc** (or ⌘C on a selection) copies for Google Docs, Confluence, email
or markdown. Plots paste back into a doc as plots.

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

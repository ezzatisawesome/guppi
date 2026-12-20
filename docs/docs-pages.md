# Docs

A doc in Guppi is a write-up with live plots and tables of your runs in it: a
test report, a procedure, bench notes. Your team opens the same doc and sees
the same data.

![A doc asking why one board failed, with a plot of that run and a table of every board's result](images/doc-run-report.png)

## Make one

1. Click the Guppi logo (top left) to open **Pages**, then click **New** ▸ **Doc**.
   To make it inside a folder, right-click the folder in the Folders panel and
   choose **New doc**.
2. Type a title over "Untitled". That's the doc's name.
3. Write. It saves as you type.

## Type / to add things

On a new line, type `/` and pick from the list. Keep typing to narrow it.

![The list that opens when you type / in a doc](images/doc-slash-menu.png)

| Pick | To add |
|---|---|
| Plot | a live plot from one of your data views |
| Run | a link to a run, with its pass or fail |
| Test step | a checklist item that ticks itself when that test passes |
| Table | your boards by serial, runs, tests, or rows you type ([Tables](tables.md)) |
| Image | a photo or screenshot (you can also paste one) |
| Panel | a note, warning or question box |
| Equation | a formula (LaTeX) |
| Columns | two or more blocks side by side |

Paste a run's link and it becomes a run link.

## Plot a run in a doc

1. Open the data view with the plots you want. In **Runs**, double-click the
   run; the plots jump to it.
2. In the doc, type `/`, choose **Plot**, and pick that data view. The plot
   shows that run's time window.
3. To change what it shows, click **Open in data viewer** above the plot and
   edit there.

## Share it

- Everyone in your organization can open every doc. Send them its link from
  the address bar.
- For anyone else, click **Copy doc** (top right) and paste into email,
  Google Docs, Word or Confluence. Plots paste as pictures.
- There's no PDF button: paste into Google Docs or Word and save as PDF there.

## Layout

| To | Do |
|---|---|
| Make a block wider or narrower | Drag the grip at its side. |
| Move a block | Drag the handle at its top left. |
| Put blocks side by side | Drop one on another's side, or type `/columns`. |
| Move the split | Drag the grip between two columns. |

## Write the file

A doc is a markdown file, `docs/<name>.md`, in your rig's workspace. Edit it
with `guppi pull`, `guppi push --check`, `guppi push`; the check flags missing
views, bad windows, empty links and unstored images.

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

- A plot needs `view`. Set `from`/`to`, or it shows the view's saved window.
  `run`, `rig`, `panels` and `signals` narrow it.
- `run:<run id>` links a run (the first column of `guppi runs`, or what follows
  `?run=` in its link); a plot's `run:` key takes `exec:<run id>`.
  `test:<script name>` in a checklist item makes a test step.
- Panels are `> [!KIND] title`: `NOTE`, `TIP`, `IMPORTANT`, `WARNING`,
  `CAUTION`, `QUESTION`. `$…$` and `$$…$$` are LaTeX.
- `guppi image scope.png` stores a picture and prints its markdown.
- Side-by-side blocks sit between `<!-- layout columns=60/40 -->`,
  `<!-- column -->` and `<!-- end layout -->`.
- `guppi ls --refs data-views/<name>.json` lists the docs that plot a view.

The `guppi-docs` skill lets an AI agent write a report from your runs
([pages as code](dashboards.md#build-one-with-an-ai-agent-or-as-a-file)).

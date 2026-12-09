# PCBs

A PCB page shows a KiCad board with every net, its probe point, the nearest
ground and live readings.

## Open a board

Choose **New ▸ PCB** in a folder, then drop a `.kicad_pcb` on it. The file
stays in your browser; the workspace keeps its name, hash, tags and probe
points. Each teammate drops in their own copy. You need WebGL 2.

- Hover a pad for its part, pin, value and net. Press `/` to search.
- Click a net to go to its probe point and nearest ground. Click another pad,
  via or ground pin to probe or clip there instead.
- **Read by…** on a net's tag shows a rig measurement live on its label.

| Key | Action |
|---|---|
| `F` | flip front/back |
| `+` `-` `0` | zoom, fit |
| `N` `P` | next, previous net |
| `G` | hide ground |
| `T` | **Read by…** for the current net |
| ⌘Z, ⌘⇧Z | undo, redo |

## Query from the terminal

```
guppi board nets MPPTControl.kicad_pcb              # every net: pins, probe point, ground
guppi board net MPPTControl.kicad_pcb VSNS          # what a net touches
guppi board part MPPTControl.kicad_pcb U3           # a part's pins and nets
guppi board between MPPTControl.kicad_pcb PANEL_IN VSNS  # parts on both nets
guppi board ls                                          # PCB pages
```

Name a net with or without its sheet path (`/VSNS` or `VSNS`).

To let AI apps and teammates read a board by its PCB page name instead of the
file, share its index with **Let AI assistants read this board**, or
`guppi board share coupon MPPTControl.kicad_pcb`. `guppi board unshare coupon`
stops. The file itself is never shared.

## Ask for a probe

Ask the person at the bench to probe a net:

```
guppi board map coupon VSNS scope1.ch2.vavg          # this signal reads the net, live on its label
guppi board ask coupon VSNS --at TP1.1 --channel scope1.ch2.vavg \
  --note "Divider output: expect PANEL_IN/12" --wait
```

The PCB shows the spot, ground, live reading and note, with **Done** (Enter)
and **Skip**. Requests queue. `--wait` returns the reading once answered (up to 600 s).
`guppi board asks coupon` lists requests.

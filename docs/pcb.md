# PCB viewer

Open your KiCad board in Guppi to find any net, see where to probe it and the
nearest ground, and watch a live reading on it while you probe.

![A board with three nets picked: each label names the net and its probe point, and +5V shows a live reading from the supply](images/pcb-viewer.png)

## Make one

1. In the Folders panel, right-click a folder and choose **New PCB**.
2. Drop your `.kicad_pcb` file on the page, or click **Choose file**.

The file stays in your browser; Guppi keeps only its name and your probe
points. Each teammate drops in their own copy once. You need a browser with
WebGL 2 (any recent Chrome, Edge, Firefox or Safari).

## Probe a net

1. Press `/` (or click the magnifier) and type a net or part name, like `SDA`
   or `U3`. Press Enter.
2. The net lights up with a label at its probe point (`TP3.1` is pin 1 of
   test point TP3) and a ⏚ on the nearest ground pin.
3. To probe somewhere else, click another pad, via or ground pin on the net.
4. To see a live value on the label, click **Read by…** in the box beside the
   net and pick the rig signal that measures it (a meter, scope or DAQ channel).

Hover any pad for its part, pin, value and net.

| Key | Does |
|---|---|
| `F` | flip to the back (or front) |
| `+` `-` `0` | zoom in, out, fit |
| `N` `P` | next, previous net |
| `G` | hide grounds |
| `T` | **Read by…** for the current net |
| ⌘Z, ⌘⇧Z | undo, redo |

## Let an AI assistant use the board

Click **AI** on the toolbar and turn on **Let AI assistants read this board**.
That shares the board's nets, parts and probe points with your workspace, never
the file. An assistant can then find nets and ask you to probe one.

## Query from the terminal

```
guppi board nets MPPTControl.kicad_pcb              # every net: pins, probe point, ground
guppi board net MPPTControl.kicad_pcb VSNS          # what a net touches
guppi board part MPPTControl.kicad_pcb U3           # a part's pins and nets
guppi board between MPPTControl.kicad_pcb PANEL_IN VSNS  # parts on both nets
guppi board ls                                          # PCB pages
```

Name a net with or without its sheet path (`/VSNS` or `VSNS`).
`guppi board share coupon MPPTControl.kicad_pcb` does what the **AI** switch
does for the PCB page named `coupon`; `guppi board unshare coupon` stops it.

## Ask for a probe

An assistant or script can ask the person at the bench to probe a net:

```
guppi board map coupon VSNS scope1.2.vavg          # this signal reads the net, live on its label
guppi board ask coupon VSNS --at TP1.1 --channel scope1.2.vavg \
  --note "Divider output: expect PANEL_IN/12" --wait
```

The PCB shows the spot, ground, live reading and note, with **Done** (Enter)
and **Skip**. Requests queue; `guppi board asks coupon` lists them. `--wait`
returns the reading once answered (up to 600 s).

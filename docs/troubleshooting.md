# Troubleshooting

Symptoms and their fixes, grouped by where they show up.

## Start here

```
guppi doctor                             # rig problems, worst first
curl http://localhost:8000/health        # expect {"status":"ok",...,"postgres":"ok"}
```

Server logs print in the terminal running `guppi up`. The rack also logs to
`~/.guppi/logs/rack.log` in UTC (set `GUPPI_LOG_FILE` to move it). For every
SCPI exchange, run `guppi rack --verbose`.

When you file a bug, include `guppi --version` and the last screen of
`guppi up`.

## Install and update

### `Couldn't add the pgdg apt repo`

Your Debian or Ubuntu ships PostgreSQL older than 15. Install PostgreSQL 15 or
later yourself, then re-run the installer.

### `guppi: command not found` right after installing

That terminal started before the install. Open a new one (over SSH: log out and
`ssh` in again).

### `error: externally-managed-environment` from pip

Your Python (a Pi, recent Debian or Ubuntu, Homebrew) won't take packages
system-wide. Make an environment once and install there:
`python3 -m venv ~/guppi-env`, `source ~/guppi-env/bin/activate`, then
`python -m pip install guppi-py` ([details](scripts.md#1-install-guppi-py)).

### No network, or GitHub unreachable

The installer needs internet once, to reach github.com. Connect and re-run it.

### Windows install stops at step 4 on a company network

The installer uses Windows' proxy, PAC scripts included. If that proxy is wrong
or needs a login, set yours and re-run the installer:

```
$env:HTTPS_PROXY = 'http://proxy.example.com:8080'
```

uv must reach github.com, pypi.org and files.pythonhosted.org.

### `No public release found`

Check the [releases page](https://github.com/ezzatisawesome/guppi/releases)
has assets, or pin a release with `GUPPI_REF=v0.1.0`.

### Windows update stops on a folder in use

Close the program holding the named folder (Explorer, a terminal, antivirus).
Then run `guppi update` again.

### `rest exited — stopped the hub`

Re-run the install command.

### Permission errors, or tempted to use `sudo`

Never run `guppi` or `guppi rack` under sudo; it leaves root-owned files.
Reinstall to fix USB permissions. If an update needs sudo, run
`sudo guppi update` from your own login, not a `sudo -i` shell.

## The app

### The page doesn't load

Start the bench with `guppi up`. It doesn't restart after a reboot or when its
terminal closes.

From another computer, `http://<name>.local:8000` needs your network to pass
`.local` names: if it doesn't open, use the rig's IP address instead
(`hostname -I` on the rig's box prints it). A Windows or Mac rig answers only
itself until you re-run its installer with the network option
([Install](install.md)).

### The page says API-only, or returns 404s

Re-run the installer to fetch the UI.

### The page loads but shows no live data

Allow ports 8000, 9222 and 3010 through any firewall between you and the
bench. Check the `guppi up` terminal for NATS errors.

### The page loads in one browser but not another

Turn off "always use secure connections" for the site; the hub serves only
`http://`. Disable Shields, VPN or proxy extensions.

### Controls are greyed out: `… has control of this rig`

One browser drives a rig at a time; others watch. Open the rig menu in the
header and click **Take over**, or ask them to **Release**. **View only** means
the rig hasn't run `guppi control allow`.

### Times on charts are off by hours

Charts show your browser's time zone. Set another under **Settings** (profile
menu) › **Data** › **Display time zone**. The rack's log file is in UTC.

### Charts stop or data is missing

Check the rack is connected and the signal path hasn't changed. Check free disk
space where the [data lives](install.md#where-files-live). A full disk stops recording; prune unused
channels in the Storage tab.

## Instruments won't connect

### A USB instrument is missing, or `access denied`

First check it's on the bus: `lsusb` (Linux) should list it, and
`guppi rack devices scan` (rack stopped) shows what Guppi sees. Not listed:
check the cable and that it's in USB (not LAN) mode. Listed but not added, or
the log says `present on the USB bus but access denied`: on Windows, install
NI-VISA, Keysight IO Libraries or WinUSB (Zadig); on Linux, refresh the udev rule without replugging, then restart the rack:

```
sudo udevadm trigger --subsystem-match=usb --action=change
```

Or re-run the installer.

### A LAN instrument isn't found

Scan lists only instruments that announce themselves. On the Devices page,
open **What was searched** under the Found list, type its address into **Also scan** and click **Scan**, or
set `network_scan: probe` in [rig_config.yml](rig-config.md) if you own the
network.

### `… is already in use by device '…' in this rack`

One instrument is declared twice, often once by hand and once by the scan.
Keep one entry in `rig_config.yml`, then `guppi rack restart`.

### A network instrument moved, or two identical ones swapped

The rack re-finds a moved instrument by identity after 3 failed connects, but
refuses when two match. Add `serial:` to each
([Add two identical instruments](add-instruments.md#add-two-identical-instruments)),
or change the address on its row's **Connection** tab, under **Advanced**.

### A serial port points at another device after a reboot

`/dev/ttyACM0` and `COM` numbers follow plug order. Use
[a pinned name](add-instruments.md#pin-serial-ports).

### `… is already held by another process (pid …)`

A rack that didn't exit cleanly still holds the serial port. The same log line
prints the command that stops it: run that, then `guppi rack restart`.

### `… identified as …, which does not match the expected model`

The address reaches a different instrument. Stop the rack, run
`guppi rack devices scan` to find the right address, then fix it on the Devices
page (its row's **Connection** tab, under **Advanced**) or in `rig_config.yml`.

### `No route to host`

Nothing answered on that subnet. Read the instrument's IP off its front panel
and declare it. Pin the port with `ethernet.iface:` if it has a static IP.

### A device says `connecting (retry N, last error …)`

The last error says why. Devices connect after the rack is ready, each on its
own, so a slow instrument never holds up the others.

### No LAN instruments found on a Mac

Allow your terminal app in System Settings ▸ Privacy & Security ▸ Local
Network, then restart the bench.

## Rig

### The rig stopped after a reboot

Nothing starts on boot. Run `guppi up` again, inside tmux to survive closing
SSH ([Run Guppi in the background](install.md#run-guppi-in-the-background)).

### `Can't reach … is its hub running?` or `Could not reach the hub`

Start the bench with `guppi up`. `guppi use` shows which hub the CLI talks to;
`guppi use <bench>` changes it.

### The rig doesn't appear

Check `guppi rack` is running and printed a scan result. On a separate rack
machine, run `curl http://<hub>:8000/health`. If the hub's IP changed, set
`GUPPI_AGENT_URL=http://<hub>.local:8000` in `~/.guppi/config.env` and
restart `guppi rack`.

### `rig offline` after linking the rig

Wait about 10 s, then check the rack terminal for connection errors.

### The rig is in the wrong organization (cloud)

On **All rigs** (the rig name in the header), hover the rig's card and click
the transfer arrow (**Transfer**). History
moves with it. Only the account that paired the rig can transfer it.

### An AI app can't run tests or set instruments

On the rig's box, run `guppi control allow --agents`. A rack paired to a remote
hub also needs `guppi control allow`.

## Runs

### `NameError: name 'PSU1' is not defined`

Import the plugs and use them by module: `from guppi import plugs`, then
`@htf.plug(psu=plugs.PSU1)`.

### `guppi.plugs.PSU1: rig devices are only available when the test runs on a rack`

The file ran with plain `python`. Run it with `guppi run <file>.py`.

### `Not a parameter of this test: …`

The `--param` name isn't one the test reads with `param()`. The message lists
the ones it has.

### A phase stops after 3 minutes

OpenHTF times out a phase at 180 s. Raise it:
`@htf.PhaseOptions(timeout_s=900)`.

### A run won't start after a safety trip

Click the red alert pill at the top of the app and **Re-arm**, or run `guppi safety clear`.

### `probable short on sas1.5`

A source sat in current limit below half its setpoint, so the rack turned it
off. Check the wiring. For a load meant to run that way, set
`short_guard: false` on the device.

### `SetpointMismatch` or `ReadbackMismatch`

The write didn't take. Check the instrument's mode and power envelope.

### `… applies only with mode …`

Set the mode first, with `set_mode(ch, "CC")` or its dropdown.

### `unknown key '…' — did you mean …?`

A typo in `rig_config.yml`. Fix it; `guppi rack config check` lists them all.

### `has unknown type '…'`

`type:` matches no loaded driver. The message names any driver that failed to
import, and why.

### `guppi update`, a stop or `guppi rack restart` is refused

A test is running or an output is on. Add `--force` to turn outputs off and
proceed.

## Scripts

### `guppi: no rig at 127.0.0.1:8081`

Start the bench, or set `GUPPI_HOST` / `GUPPI_PORT`. A rack on another machine
needs `GUPPI_SCRIPTS_HOST=0.0.0.0`. See [Bring anything into Guppi](scripts.md).

### `the rig refused this script: 'x' is already running` (or `… a device`)

Set a different `GUPPI_NAME`, or stop the other copy.

## Ports

### A port is already in use

Guppi uses 8000, 4222, 9222, 3010, Postgres (55432 on Mac and Windows), 8080
for the rack and 8081 for scripts. Find the owner:

```
lsof -nP -iTCP:8000 -sTCP:LISTEN                                                    # Mac, Linux
Get-NetTCPConnection -State Listen -LocalPort 8000 | % { Get-Process -Id $_.OwningProcess }   # Windows
```

### `port 8080 is already in use`

A rack is already running: stop it with the command the error prints
(`pkill -f src/main.py` on Mac and Linux). If another program owns 8080, move
the rack with `RACK_PORT` (not 8081).

### Ports in use after force-quitting `guppi up` on a Mac

```
pkill -f guppi_cli.hub
```

## Start over

Stop `guppi up`, [uninstall with `GUPPI_PURGE_DATA=1`](install.md#uninstall)
(this deletes all recorded data), then re-run the installer. If `guppi` itself
is broken, uninstall with the installer. On Linux:

```
curl -fsSL https://github.com/ezzatisawesome/guppi/releases/latest/download/install.sh | sudo GUPPI_PURGE_DATA=1 bash -s -- --uninstall
```

On Windows:

```
& ([scriptblock]::Create((irm https://github.com/ezzatisawesome/guppi/releases/latest/download/install.ps1))) -Uninstall -Purge
```

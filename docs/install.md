# Install

Install Guppi on each platform, split it across two machines, and upgrade.
Your **rig** is the **rig's box**, the computer your instruments plug into and
Guppi runs on (any computer, your laptop too), plus everything wired to it. Guppi
itself is two programs: the **hub** (the web app and the database) and the
**rack** (the part that talks to your instruments) ([Concepts](concepts.md)).

## Linux and Raspberry Pi

```
curl -fsSL https://github.com/ezzatisawesome/guppi/releases/latest/download/install.sh | sudo bash
```

- Needs 64-bit Debian 11+, Ubuntu 20.04+ or 64-bit Raspberry Pi OS (Lite or desktop), on arm64 or amd64, with systemd.
- Installs PostgreSQL, the hub (web app) and the rack (instrument control), and pairs them. Takes 2–4 minutes on a Pi.
- Set a hostname (`sudo hostnamectl set-hostname bench`), run `guppi up`, and browse to `http://bench.local:8000`.
  Plain Debian and Ubuntu need `sudo apt install avahi-daemon` for `.local` names.

Add `--no-rack` to install only the hub. See [Hub and rack on two machines](#hub-and-rack-on-two-machines).

## Windows

In a normal PowerShell window, not as administrator:

```
irm https://github.com/ezzatisawesome/guppi/releases/latest/download/install.ps1 | iex
```

- Needs Windows 10 (1803+) or 11. Installs for your user in `%LOCALAPPDATA%\Guppi`; no services.
- Open a new terminal afterwards, or `guppi` isn't found.
- Needs ports 8000, 4222, 9222, 3010 and 55432 free. The installer names any program holding one.
- USB instruments need NI-VISA or Keysight IO Libraries, or WinUSB via Zadig.
- MCC DAQs aren't supported. The rack can't add addresses to reach other subnets.
- Guppi runs while its PowerShell window is open: closing it, logging off or a restart
  stops it, so run `guppi up` again after one.
- Windows Update can restart the PC mid-test: set active hours or pause updates for long runs.
- Sleep pauses the bench, and Windows sleeps on its own when idle. For long runs, set
  Settings › System › Power › Screen and sleep › "put my device to sleep after" to
  **Never** when plugged in.

The app opens only on this PC. To open it from other computers, stop Guppi (Ctrl-C
in its window), re-run the installer with `-Network` (it updates in place and keeps your
settings and data), and allow the firewall prompt. On a company PC you may not be
allowed to: ask IT to allow inbound TCP 8000, 9222 and 3010 ([Ports](#ports-and-firewall)).

```
& ([scriptblock]::Create((irm https://github.com/ezzatisawesome/guppi/releases/latest/download/install.ps1))) -Network
```

The local hub has no login, so anyone on the network can use your instruments.
If Windows asks which networks to allow, choose **Private** only (an office PC on a
**Domain** network needs that ticked too). `-LocalOnly` undoes it. Keep `-Network` while a rack
on another computer is linked to this hub.

## Mac

Apple Silicon, macOS 12 or later, no sudo:

```
curl -fsSL https://github.com/ezzatisawesome/guppi/releases/latest/download/install-mac.sh | bash
```

- Installs for your user in `~/Library/Guppi`. Open a new terminal, then run `guppi up`.
- Re-run with `bash -s -- --network` to open the app to other computers; `--local-only` undoes it.
- On macOS 15+, allow Local Network access when asked, or LAN instruments aren't found.

## Where files live

| | Linux | Mac | Windows |
|---|---|---|---|
| Rig config, identity, logs | `~/.guppi` | `~/.guppi` | `%USERPROFILE%\.guppi` |
| Hub config (`hub.env`) | `/etc/guppi` | `~/Library/Guppi/etc` | `%LOCALAPPDATA%\Guppi\etc` |
| Data and captures (`artifacts/`) | `/var/lib/guppi` | `~/Library/Guppi/data` | `%LOCALAPPDATA%\Guppi\data` |
| Workspace: tests and their files (`tests/`) | `~/guppi-workspace` | `~/guppi-workspace` | `%USERPROFILE%\guppi-workspace` |

The workspace is on the rig's box. Change it in Settings, or set
`GUPPI_WORKSPACE_PATH`.

## Free disk space

Guppi keeps telemetry until you delete it. In a data view, the **Storage** tab
shows what each channel holds and deletes old data. From the CLI,
`guppi runs rm ID…` deletes runs and their captures, and `guppi signals rm`
deletes stored channels after writing a CSV backup:

```
guppi signals ls                              # most samples first
guppi signals rm 'psu1.*' --before 30d        # history older than 30 days
```

## Ports and firewall

The app is at `http://<rig>:8000`, where `<rig>` is the rig's box's name plus `.local` or
its IP address (`hostname -I` on Linux, `ipconfig` on Windows). Open these between
the browser and the rig:

| Port | For |
|---|---|
| 8000 | The app and the hub's API |
| 9222 | Live data in the browser (NATS WebSocket) |
| 3010 | History reads (PostgREST) |
| 4222 | A rack on another machine (NATS) |

The rack's own ports (8080, 8081) stay on `127.0.0.1`. All of them:
[Architecture](architecture.md).

## Run Guppi in the background

```
guppi up
```

Starts the hub and the rack in split panes; Ctrl-C stops both (it asks first while a test runs or an output is on). `--no-split` prints
one labelled stream. `guppi hub` and `guppi rack` run each half alone.

Guppi doesn't start itself when the rig's box starts: after a reboot, run
`guppi up` again. To keep it running after you close SSH, use tmux:

```
tmux new -s bench        # then run guppi up; Ctrl-b d detaches
tmux attach -t bench     # reattach later
```

Check the hub with `curl http://localhost:8000/health` (`curl.exe` on Windows).

## Link a rig to Guppi Cloud

To use Guppi Cloud with no local hub, install only the rack (Linux or Raspberry Pi):

```
curl -fsSL https://github.com/ezzatisawesome/guppi/releases/latest/download/install.sh | sudo bash -s -- rack
```

Pick **Guppi Cloud** at the prompt. Run `guppi rack` and open the link it
prints in a browser signed in to [app.guppidev.com](https://app.guppidev.com).

To move a running bench to the cloud (Linux, Mac or Windows): run
`guppi control cloud`, `guppi login`, then `guppi rack restart`.

Either way, run `guppi control allow` on the rig's box. Until then the
cloud can watch the rig but not drive it.

To copy the rig's local history into Guppi Cloud: `guppi login`, then
`guppi migrate` (re-runs resume; `--include-artifacts` adds captures; see
[CLI](cli.md#on-the-rigs-box)).
To share the rig with a team, see [Teams and Guppi Cloud](teams-and-cloud.md).

## Hub and rack on two machines

Use this when the instruments are wired to a different computer from the hub:

```
# on the hub's box
curl -fsSL https://github.com/ezzatisawesome/guppi/releases/latest/download/install.sh | sudo bash -s -- --no-rack
# on the rig's box (bench.local = the hub's name)
curl -fsSL https://github.com/ezzatisawesome/guppi/releases/latest/download/install.sh | sudo GUPPI_AGENT_URL=http://bench.local:8000 bash -s -- rack
```

Without `GUPPI_AGENT_URL`, the rack installer asks which hub to pair with. Use the
hub's `.local` name, not an IP: the rack keeps it, and an IP can change.

Start `guppi hub` on the hub's box and `guppi rack` on the rig's box. The rack
prints a link: approve it in the browser or with `guppi link <link>`. Then run
`guppi control allow` on the rig's box so the hub can actuate hardware.

## Drivers that need extra dependencies

Which hardware needs which extra: [Install a vendor library](add-instruments.md#install-a-vendor-library).
MCC DAQs also need the OS's `libusb-1.0`.

The installer adds an extra when the hardware is plugged in. For hardware you'll
add later, set `GUPPI_RACK_EXTRAS`:

```
curl -fsSL …/install.sh | sudo GUPPI_RACK_EXTRAS=daq bash
```

On a running bench, install into the rack with `guppi rack deps install daq`.
`guppi rack deps list` shows the extras. `guppi rack config check` reports any
missing ones.

Where no `libuldaq` wheel exists, such as 32-bit Pi OS, build it from source:

```
sudo apt-get install -y gcc g++ make bzip2 libusb-1.0-0-dev
curl -fsSL https://github.com/mccdaq/uldaq/releases/download/v1.2.1/libuldaq-1.2.1.tar.bz2 | tar -xj
cd libuldaq-1.2.1 && ./configure && make -j"$(nproc)" && sudo make install && sudo ldconfig
```

## The CLI on another machine

Install only the CLI to drive a rig from a laptop, or to use Guppi Cloud. No admin rights needed:

```
# macOS or Linux
curl -fsSL https://github.com/ezzatisawesome/guppi/releases/latest/download/install.sh | bash -s -- cli

# Windows (PowerShell)
& ([scriptblock]::Create((irm https://github.com/ezzatisawesome/guppi/releases/latest/download/install.ps1))) -Cli
```

Then point it at your rig's box:

```
guppi use bench.local     # its hostname or IP
guppi rigs                # check you can see it
```

## Update

```
guppi update
```

Stops a rig running under `guppi up`, re-runs the installer and refreshes the
skills. Data is kept; a hub that fails to start rolls back. Refused while a test
runs or an output is on; `--force` overrides. With only the CLI installed, it
upgrades the CLI.

If `guppi update` says "Nothing to update here", re-run the install line once.

## Uninstall

`guppi uninstall` removes Guppi and keeps your data. Set `GUPPI_PURGE_DATA=1` first to delete it too
(PowerShell: `$env:GUPPI_PURGE_DATA='1'`).

## Pinning a version

Use the installer from a specific [release](https://github.com/ezzatisawesome/guppi/releases):

```
curl -fsSL https://github.com/ezzatisawesome/guppi/releases/download/v0.29.0/install.sh | sudo bash
```

`guppi update` always moves to the latest release. To keep several rigs on one
version, run the same pinned installer on each instead.

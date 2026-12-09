# Install

Install the bench on each platform, split it across two machines, and upgrade.

## Linux and Raspberry Pi

```
curl -fsSL https://github.com/ezzatisawesome/guppi/releases/latest/download/install.sh | sudo bash
```

- Needs 64-bit Debian 11+, Ubuntu 20.04+ or Raspberry Pi OS Lite 64-bit, on arm64 or amd64, with systemd.
- Installs PostgreSQL, the hub (web app) and the rack (instrument control), and pairs them. Takes 2–4 minutes on a Pi.
- Set a hostname (`sudo hostnamectl set-hostname bench`) and browse to `http://bench.local:8000`.
  Plain Debian and Ubuntu need `sudo apt install avahi-daemon` for `.local` names.

Add `--no-rack` to install only the hub. See [A bench split across two machines](#a-bench-split-across-two-machines).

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
- Windows Update can restart the PC mid-test: set active hours or pause updates for long runs.
  Closing the lid or choosing Sleep pauses the bench.

The dashboard opens only on this PC. To open it from other computers, re-run with `-Network`
and allow the firewall prompt:

```
& ([scriptblock]::Create((irm https://github.com/ezzatisawesome/guppi/releases/latest/download/install.ps1))) -Network
```

The bench has no login, so anyone on the network can use your instruments. On older
Windows, tick only **Private**. `-LocalOnly` undoes it. Keep `-Network` while a rack
on another computer is linked to this hub.

## Mac

Apple Silicon, macOS 12 or later, no sudo:

```
curl -fsSL https://github.com/ezzatisawesome/guppi/releases/latest/download/install-mac.sh | bash
```

- Installs for your user in `~/Library/Guppi`. First start: `~/Library/Guppi/bin/guppi up`.
- Re-run with `bash -s -- --network` to open the dashboard to other computers; `--local-only` undoes it.
- On macOS 15+, allow Local Network access when asked, or LAN instruments aren't found.

## Uninstall

`guppi uninstall` removes Guppi and keeps your data. Set `GUPPI_PURGE_DATA=1` first to delete it too
(PowerShell: `$env:GUPPI_PURGE_DATA='1'`).

## Where files live

| | Linux | Mac | Windows |
|---|---|---|---|
| Rig config, identity, logs | `~/.guppi` | `~/.guppi` | `%USERPROFILE%\.guppi` |
| Hub config (`hub.env`) | `/etc/guppi` | `~/Library/Guppi/etc` | `%LOCALAPPDATA%\Guppi\etc` |
| Data and captures (`artifacts/`) | `/var/lib/guppi` | `~/Library/Guppi/data` | `%LOCALAPPDATA%\Guppi\data` |

## Running the bench

```
guppi up
```

Starts the hub and the rack in split panes; Ctrl-C stops both. `--no-split` prints
one labelled stream. `guppi hub` and `guppi rack` run each half alone.

Nothing starts on boot. To keep the bench running after you close SSH, use tmux:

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
prints, signed in.

To move a running bench to the cloud (Linux or Mac): run `guppi control cloud`,
`guppi login`, then `guppi rack restart`.

Either way, run `guppi control allow` to let the cloud actuate hardware.
To share the rig with a team, see [Teams and Guppi Cloud](teams-and-cloud.md).

## A bench split across two machines

Use this when the instruments are wired to a different box from the hub:

```
curl -fsSL …/install.sh | sudo bash -s -- --no-rack      # on the hub box
curl -fsSL …/install.sh | sudo GUPPI_AGENT_URL=http://bench.local:8000 bash -s -- rack   # on the rack box
```

Without `GUPPI_AGENT_URL`, the rack installer asks which hub to pair with. Use the
hub's `.local` name, not an IP.

Start `guppi hub` on the hub box and `guppi rack` on the rack box. The rack
prints a link: approve it in the browser or with `guppi link <link>`. Then run
`guppi control allow` on the rack box so the hub can actuate hardware.

## Drivers that need extra dependencies

| Hardware | Extra |
| --- | --- |
| USB-CAN adapters | `can` (installed by default) |
| MCC / Digilent USB DAQs | `daq` (plus the bundled `libuldaq` wheel; needs OS `libusb-1.0`) |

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

Install only the CLI to drive a bench from a laptop, or to use Guppi Cloud. No admin rights needed:

```
# macOS or Linux
curl -fsSL https://github.com/ezzatisawesome/guppi/releases/latest/download/install.sh | bash -s -- cli

# Windows (PowerShell)
& ([scriptblock]::Create((irm https://github.com/ezzatisawesome/guppi/releases/latest/download/install.ps1))) -Cli
```

Then point it at your bench:

```
guppi use condor          # the bench's hostname or IP
guppi rigs                # check you can see it
```

## Update

```
guppi update
```

Stops a bench running under `guppi up`, re-runs the installer and refreshes the
skills. Data is kept; a hub that fails to start rolls back. Refused while a test
runs or an output is on; `--force` overrides. With only the CLI installed, it
upgrades the CLI.

If `guppi update` says "Nothing to update here", re-run the install line once.

## Pinning a version

Use the installer from a specific [release](https://github.com/ezzatisawesome/guppi/releases):

```
curl -fsSL https://github.com/ezzatisawesome/guppi/releases/download/v0.29.0/install.sh | sudo bash
```

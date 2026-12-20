# Add an instrument

Get an instrument onto the rig so you can watch its readings, change its
settings, and use it in tests. For the models Guppi drives, see
[Supported instruments](instruments.md). Guppi has no driver for it, or it's
the board you're testing? [Bring anything into Guppi](scripts.md). Examples:
[motor power and temperatures](daq.md), [a pressure sensor](example-pressure-sensor.md),
[your board over USB serial](example-board-serial.md).

Adding an instrument writes it into `~/.guppi/rig_config.yml`; you can also
edit that file by hand ([Configure your rig](rig-config.md)).

## Add from the Devices page

1. Click the rig's name in the app header and choose **Devices**.
2. Click **Scan**. New instruments show in the **Found** list.
3. Click **Add** on one, or **Add all**. If no driver matched, click
   **Pick driver**.

Not listed? Click **Add by model**, pick the driver and enter its address: a LAN
instrument's is `TCPIP0::192.168.1.50::INSTR` (its IP in the middle), a serial
one's `ASRL/dev/ttyUSB0::INSTR` ([a name that doesn't move](#pin-serial-ports)).

![Add by model: type a maker or model number and pick the driver](images/add-by-model.png)

Scan finds network instruments that announce themselves. For one it misses,
open **What was searched** under the Found list, type its IP into
**Also scan**, and click **Scan**.

Each instrument gets an id, like `psu1`, shown under its name. Tests, scripts
and the CLI use it.

## Change a setting while it runs

On the Devices page, click the instrument: click a setting, type the value and
click **Set**, or click **Off**/**On** to switch an output. More, including a
dashboard, Python and the CLI: [Dashboards](control.md#without-a-dashboard-the-devices-page).

## Turn an instrument off

On the Devices page, switch off **In use** on its row: it isn't polled or
recorded until you switch it back. In `rig_config.yml`, the same is
`enabled: false`.

## Capture a scope screenshot

A scope whose driver can take a screenshot has a capture screenshot button in
its panel on the Devices page, or run `guppi send scope1.capture_screenshot`.
The image is kept on the rig's timeline. In a test, call `capture_screenshot()`
on the scope's plug. Commands, raw SCPI and
recording: [CLI](cli.md#change-an-instrument-while-it-runs).

## Add two identical instruments

Give each entry under `rig:` › `devices:` in `rig_config.yml` its `serial:` (the serial
in its `*IDN?` reply), so the rack can tell them apart, then
`guppi rack restart`:

```yaml
rig:
  devices:
    - id: psu1
      name: Supply A
      type: KeysightE36312A
      serial: MY59001234
      connection: { type: visa, address: "TCPIP0::192.168.1.40::INSTR" }
    - id: psu2
      name: Supply B
      type: KeysightE36312A
      serial: MY59005678
      connection: { type: visa, address: "TCPIP0::192.168.1.41::INSTR" }
```

## When a network instrument moves

After 3 failed connects, the rack looks for the instrument by identity and
writes its new address into `rig_config.yml`. With two matching instruments
and no `serial:`, it refuses to guess.

To fix one by hand, click its row on the Devices page and change the address on
its **Connection** tab (under **Advanced**), or click **Retry** to connect again now.

## Install a vendor library

Some drivers need the vendor's Python library:

| Hardware | Extra |
|---|---|
| USB-CAN adapters | `can` (installed by default) |
| MCC / Digilent USB DAQs | `daq` |
| NI DAQs (USB-600x, cDAQ, PXIe) | `nidaq` (needs NI-DAQmx from ni.com; Windows or x86 Linux) |
| LabJack T- and U-series | `labjack` (needs LabJack's LJM library) |
| Dewesoft X-line | `opendaq` |

```
guppi rack deps list
guppi rack deps install labjack
guppi rack restart
```

To install an extra when you install Guppi, see
[Install](install.md#drivers-that-need-extra-dependencies).

## Cameras

Guppi has no built-in camera driver. [Write one](drivers.md#a-camera) in about 40
lines. To try the dashboard's
`media` block first, add a `SimCamera` device.

## Serial ports, GPIB and Windows

### Pin serial ports

`/dev/ttyACM0` and `COM3` follow plug order and can change after a reboot. Use
a stable name:

| Platform | Use |
|---|---|
| Linux | `/dev/serial/by-id/…` from `ls -l /dev/serial/by-id/`; `/dev/serial/by-path/…` if the board has no serial number |
| macOS, Windows | `hwgrep://SER=E6614103E7`; add `&n=0` or `&n=1` for a board with two ports |

`python -m serial.tools.list_ports -v` shows each `SER=`. Put the name in the
address: `connection: { type: visa, address: "ASRL/dev/serial/by-id/usb-Acme-if00::INSTR" }`.
A serial instrument not at 9600 baud also needs its rate there, `baud_rate: 115200`
([connection keys](rig-config.md#connection)).

### GPIB

GPIB needs a VISA that opens GPIB and the adapter's own driver. The address is
`GPIB0::5::INSTR`, where 5 is the instrument's GPIB address. On Windows,
install NI-VISA with NI-488.2 or Keysight IO Libraries. On Linux, install
linux-gpib, then `gpib-ctypes` into the rack's Python
([how](drivers.md#dependencies-and-packaging)).

### Windows rigs

- USB instruments need a VISA: install NI-VISA (ni.com) or Keysight IO Libraries
  (keysight.com), or bind WinUSB with Zadig, then `guppi rack restart`.
- Pin serial ports with `hwgrep://` (above); `COM` numbers move.
- MCC DAQs aren't supported.

Not connecting? See [Troubleshooting](troubleshooting.md#instruments-wont-connect).

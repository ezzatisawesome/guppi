# Configure your rig (`rig_config.yml`)

The rack reads `~/.guppi/rig_config.yml` at startup (`RIG_CONFIG_PATH`
overrides). The [**Devices** page](#the-devices-page) edits the same
file (comments kept), changes settings live and picks which readings to record.

```yaml
rig:
  id: rig1
  name: Production Test Rack
  telemetry: { measurement_interval: 0.1 }

  devices:
    - id: psu1                        # SCPI instrument: the rack owns the connection
      name: BK9130 Power Supply
      type: BK9130
      channels: [1, 3]
      connection:
        type: visa
        address: "USB0::0xFFFF::0x9130::...::INSTR"
        timeout: 10.0

    - id: pb1                         # no connection: the driver owns the link
      name: PowerBoard
      type: PowerBoard
      role: dut
      can_device: /dev/serial/by-id/usb-…-if00
      bitrate: 1000000

  safety:
    abort_limits:
      - { path: psu1.1.current, op: ">=", threshold: 3, min_duration: 0.2, label: "psu1 ch1 OC" }
      - { path: chamber1.temperature, op: ">", threshold: 80, label: "chamber over 80 C" }

  drivers: ["../firmware/tools/dut-driver"]
```

Python scripts that import `guppi` need no entry: see [Bring anything into Guppi](scripts.md).

## Top-level keys

All under `rig:`.

<!-- gen:rig-keys -->
| Key | Type | Default | Meaning |
| --- | --- | --- | --- |
| `id` | string | required | Rig id. `GUPPI_RIG_ID` overrides it once paired. |
| `name`, `description` | string | — | Labels. |
| `telemetry.measurement_interval` | seconds | `1.0` | Time between samples. |
| `devices` | list | `[]` | [The instruments](#devices). |
| `safety` | map | none | [Abort limits](#safety-abort-limits--safety). |
| `ethernet` | map | enabled | [Reach LAN instruments on other subnets](#networked-instruments--ethernet). |
| `drivers` | list | `[]` | [Custom driver](drivers.md) files or packages, relative to this file. |
| `auto_discover_instruments` | bool | `true` | Scan at startup and add undeclared instruments. |
| `network_scan` | `listen` \| `probe` | `listen` | `listen` hears mDNS and never connects. `probe` sends `*IDN?` to every host: only on a LAN the rack owns. |
| `reconnect_interval` | seconds | `5.0` | Longest connect-retry wait (backoff starts at 0.5 s). Minimum 0.25. |
<!-- /gen:rig-keys -->

## Devices

SCPI instruments get a `connection:` block and the rack opens them. CAN, I²C,
HTTP and vendor-library devices omit it; the driver opens them. Other keys
(`can_device`) go to the driver's constructor by name.

<!-- gen:device-keys -->
| Key | Type | Default | Meaning |
| --- | --- | --- | --- |
| `id` | string | required | Unique id used in paths. `system`, `execution`, `artifact`, `test` are reserved. |
| `name` | string | required | Label in the app. |
| `type` | string | required | Driver name ([Supported instruments](instruments.md)); one covers a family (`BK9115`: 9115–9117). |
| `connection` | map | — | [How the rack opens it](#connection). Omit it when the driver opens its own link. |
| `enabled` | bool | `true` | `false` skips the device. |
| `role` | `device` \| `dut` | `device` | Bench equipment or the DUT. |
| `serial` | string | — | `*IDN?` serial: tells two identical instruments apart and re-finds a moved one. |
| `mac` | string | found | MAC address it was heard from; the instrument port asks a known MAC at once. |
| `rate_hz` | number | interval | Per-device sample rate. |
| `num_channels` | int | driver | Channel count, where the driver asks. |
| `channels` | int \| list | all | Channels to expose (count or list). Channel-based drivers only. |
| `poll_channels` | int \| list | all | Of those, channels to stream; the rest stay settable. |
| `poll` | list | all | Signals to stream (`["1.voltage", "*.frequency"]`). `[]` streams none. |
| `measurements` | list | `[]` | [Scope measurements](#scope-measurements) to stream, as `channel.name`. |
| `control_timeout_s` | seconds | — | Shorter timeout for control reads. |
| `discover` | bool | `false` | Signals arrive at runtime. |
| `powered_by` | path \| map | — | Supply output powering it (`psu1.1`, or per part `{bq1: sas1.5}`). While off, commands are refused; settings restore on return. |
| `not_fitted` | list | — | Parts or channels the board doesn't carry; left out everywhere. |
| `short_guard` | bool \| map | on | Off and abort when a source sits in current limit under half its setpoint for 1 s. Tune: `{hold_s, fraction, min_current_a}`. |
| `safe_state` | map | driver | Shutdown state per actuator: `{set_open: false}`. `null` leaves one alone. |
| `safe_after` | list | — | Devices that go safe before this one. Rig-wide: `safety.shutdown_order: [valve1, psu1]`. |
| `safe_at` | `run_end` \| `abort` | `run_end` | When to go safe. Chambers and gas flow default to `abort`. |
| `first_contact` | bool | `true` | `false` skips reading every setting after connect. |
| `hardware_record` | bool | `true` | Apply what a check of this model and firmware found it lacks or ignores: those settings are refused, with the reason. `false` drives it as the driver is written. |
| `log_scpi` | bool | `false` | Log all SCPI traffic. |
<!-- /gen:device-keys -->

### `connection`

| Key | Type | Default | Meaning |
| --- | --- | --- | --- |
| `type` | string | `visa` | `visa`; `tcp` or `serial` for binary protocols (Modbus); `sim` for a [simulated instrument](instruments.md#simulated-instruments). |
| `address` | string | required | VISA resource: `TCPIP0::192.168.1.50::INSTR` on the LAN, `ASRL/dev/serial/by-id/…::INSTR` for a serial instrument that takes text commands; `host:port` for `tcp`; port path for `serial`. |
| `timeout` | seconds | `10` | I/O timeout. |
| `read_termination`, `write_termination` | string | — | Line endings, for raw `::SOCKET` and serial instruments. |
| `baudrate`, `parity`, `stopbits`, `bytesize` | — | `9600`, `N`, `1`, `8` | `serial` port settings. VISA `ASRL` takes `baud_rate`. |

For serial, use the stable `/dev/serial/by-id/…` path from `guppi rack devices scan`.

### Scope measurements

Tick them in the scope's **Readings** grid or list them in `measurements`;
each streams as `scope1.1.vavg`. Names: `vavg`, `vrms`, `vrms_ac`, `vpp`, `vmax`, `vmin`, `vamplitude`, `vtop`,
`vbase`, `overshoot`, `preshoot`, `frequency`, `period`, `rise`, `fall`,
`pwidth`, `nwidth`, `duty`, `nduty`, as the model supports. They use what's on
screen: set the timebase first. A DAQ970A, 34980A or Rigol M300 lists its
channels in the same grid.

### MCC DAQ

First run `guppi rack deps install daq`.

| Key | Type | Default | Meaning |
| --- | --- | --- | --- |
| `unique_id` | string | — | Serial, to pick one box when several are attached. |
| `differential` | bool | `false` | `false`: 16 single-ended inputs. `true`: 8 differential. |
| `ai_range` | volts | `10` | Full scale: 10, 5, 2 or 1. |
| `ai_channels` | int \| list | all | A count (first N) or a list; signals keep their numbers (`ai5`). A hardware scan covers `min..max`, so wire channels close together. |
| `scan_rate` | Hz | `0` | Hardware-paced samples per channel per second; `0` is software-paced. |
| `dio_outputs` | list | `[]` | DIO bits that drive out; the rest read in. |

## Networked instruments — `ethernet:`

On Linux the rack adds a temporary IP alias on each instrument's subnet. On Mac
and Windows, put the instrument on the rig's box's subnet.

| Key | Type | Default | Meaning |
| --- | --- | --- | --- |
| `enabled` | bool | `true` | `false` leaves networking alone. |
| `iface` | string | auto | Network port; auto never picks the uplink. |
| `scpi_ports` | list | `[5025, 30000]` | Raw SCPI ports to identify on. |

Routing to declared devices needs only `enabled`; adding undeclared ones also needs `auto_discover_instruments`.

## Safety abort-limits — `safety:`

A breach turns every output off, aborts the test, and refuses runs until
cleared (**Re-arm** in the alert pill at the top of the app, or `guppi safety clear`). For one
test only, use [`arm_guard`](openhtf-authoring-guide.md#6-stay-safe).

| Key | Type | Default | Meaning |
| --- | --- | --- | --- |
| `path` | string | required | Signal path, such as `psu1.1.current`. |
| `op` | `>` `>=` `<` `<=` | required | Comparison. |
| `threshold` | number | required | Signed, finite limit. |
| `min_duration` | seconds | `0` | How long the breach must last. |
| `label` | string | — | Name shown in logs and the app. |
| `id` | string | derived | Stable id. |
| `stale_trips` | bool | `true` | Trip when the signal stops arriving. |
| `stale_s` | seconds | — | How long it may go unread before that trip. |

Limits arm at rack start: `guppi rack restart` after editing. A misspelled
path arms and never trips, and no check refuses it: after the restart, find each
limit's path in `guppi catalog` (`guppi catalog load1` lists the load's).

These limits hold all the time, with or without a DUT. A `<` limit on a reading
that is 0 while nothing is connected (a battery's voltage) trips at once and
locks the rig: put limits that only make sense with the DUT on the bench in
the test, with [`arm_guard`](openhtf-authoring-guide.md#6-stay-safe), armed
once it's connected. Give a limit a `min_duration` (such as `0.5`) so one noisy
sample doesn't trip it. Limits catch slow faults; use
the instrument's OCP for fast ones. Bidirectional supplies (Keysight RP5900,
ITECH IT-M3900C) read negative while sinking: one limit per direction.

```yaml
rig:
  safety:
    abort_limits:
      - { path: psu3.1.current, op: ">=", threshold:  80, label: "source OC" }
      - { path: psu3.1.current, op: "<=", threshold: -40, label: "sink OC" }
```

## The Devices page

| Control | Does |
| --- | --- |
| **In use** column switch | Off: the instrument isn't polled or recorded. |
| **What was searched** › **Also scan** (under the Found list) | Probes one address's /24, or a range like `192.168.20.0/24`, for instruments behind a router. Works with `network_scan: listen`. |
| **Not listed? Drivers and extras** (at the foot of the driver search) | Lists custom driver paths (add or remove) and optional extras, installed or not. |
| **Run** / **Run…** | Sends a driver command from the instrument's panel; **Run…** asks for its arguments first. |

## Validate

`guppi rack config check` checks schema, drivers and dependencies, then scans
for hardware (`--no-scan` skips it). Stop the rack first (Ctrl-C where `guppi up` or `guppi rack` runs) so the scan sees its
instruments.

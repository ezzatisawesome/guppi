# Write a driver

A driver is one Python class. Write one for an instrument
[guppidev.com/instruments](https://guppidev.com/instruments) doesn't list, or for your own board.

## A minimal driver

1. Save this as `my_meter.py`:

   ```python
   from devices.core.codec import ScpiCodec
   from devices.core.device import Device, DeviceSignal


   class MyMeter(Device):
       device_type = "MyMeter"          # the `type:` in rig_config.yml
       idn_models = ("MYMETER-2000",)   # *IDN? model tokens, for scan
       category = "meter"               # auto-ids: meter1, meter2, ...

       def __init__(self, scpi: ScpiCodec):
           self.scpi = scpi

       def signals(self) -> list[DeviceSignal]:
           return [DeviceSignal(name="voltage", unit="V", label="Voltage")]

       def measure(self, name: str) -> float | None:
           if name == "voltage":
               return float(self.scpi.query("MEAS:VOLT?"))
           return None
   ```

2. Add the driver and the device to `~/.guppi/rig_config.yml`:

   ```yaml
   rig:
     drivers:
       - "/home/me/drivers/my_meter.py"
     devices:
       - id: meter1
         type: MyMeter
         connection:
           type: visa
           address: "USB0::0x1234::0x5678::SERIAL::INSTR"
   ```

3. Run `guppi rack restart` (or `guppi rack` if it isn't running). The log
   prints `Loaded 1 driver(s) from …` and `meter1.voltage` streams.

`device_type` defaults to the class name. `idn_models` matches the `*IDN?`
maker and model, ignoring case; the longest token wins.

### Where drivers load from

| Source (later wins a name clash) | Use |
|---|---|
| Built-ins | bundled with the rack |
| `guppi.drivers` entry point | an [installed package](#distribute-a-driver) |
| `GUPPI_DRIVER_PATH` | files or directories, `:`-separated (`;` on Windows): `GUPPI_DRIVER_PATH=~/my_meter.py guppi rack` |
| `drivers:` in `rig_config.yml` | the usual place; relative paths resolve against the config file |

A class loads if it subclasses `Device`, isn't abstract, and doesn't start
with `_`. After an edit, `guppi reload-driver <device>` reopens the device with
the new code (refused while a test runs).

## Choose a base class

| Base | For | Gives you |
|---|---|---|
| `Device` | a custom board, serial sensor, CAN DUT | the raw contract: `signals()` + `measure()` |
| `ScpiInstrument` | a one-shot SCPI instrument (DMM, power meter) | a managed `self.scpi` codec and connect/identify wiring |
| `ChannelInstrument` | power supplies, electronic loads | per-channel `1.voltage` / `1.current` signals, setpoints, an energizing output |
| `ScpiScope` | oscilloscopes | arm → trigger → fetch-waveform with captures |
| `SweptAnalyzer` | spectrum, network, signal analyzers | arm → sweep → fetch-trace with captures |

Core classes import from `devices.core.device`, `ScpiCodec` from
`devices.core.codec`; family bases from `devices.eload.base` (`ELoad`),
`devices.scope.base` (`ScpiScope`), `devices.rf.swept_base` (`SweptAnalyzer`).

### Channel instruments

Implement eight methods, each taking the channel first:

| Method | Returns or does |
|---|---|
| `measure_voltage`, `measure_current` | measured value |
| `set_voltage`, `set_current` | write a setpoint; call `self._validate_voltage(channel, v)` first |
| `get_voltage`, `get_current` | the setpoint, read back from the instrument |
| `get_output`, `set_output` | output state |

Without the `get_` pair, `{ch}.*_setpoint` never streams. Pin
`num_channels = 2` on a fixed-channel model. If channel select is stateful,
override `measure_channel(channel)` to read voltage, current and output in one
transaction.
Users narrow channels with `channels`/`poll_channels` in
[config](rig-config.md#devices); a raw `Device` gets that picker by declaring
its choices without touching hardware:

```python
@classmethod
def channel_choices(cls, config):
    from devices.core.device import ChannelSpec
    return {"channels": ChannelSpec(values=[1, 2, 3, 4])}
```

## Declare signals and commands with `Field`

A `Field` declares a control once and generates its signal, `set_` command, read and write:

```python
from devices.core.device import EnumOption, Field, ScpiInstrument


class AcmeSensor(ScpiInstrument):
    idn_models = ("ACME-1200",)
    category = "other"

    def fields(self) -> list[Field]:
        return [
            Field("pressure", "number", "r", unit="kPa",
                  getter=lambda: float(self.scpi.query("MEAS:PRES?").strip())),
            Field("units", "enum", "rw",
                  options=(EnumOption("KPA", 0.0), EnumOption("PSI", 1.0)),
                  getter=lambda: 0.0 if self.scpi.query("CONF:UNIT?").strip() == "KPA" else 1.0,
                  setter=lambda v: self.scpi.write(f"CONF:UNIT {v}")),
            Field("heater", "bool", "rw", energizing=True,
                  getter=lambda: self.scpi.query("OUTP:HEAT?").strip() == "1",
                  setter=lambda v: self.scpi.write(f"OUTP:HEAT {1 if v else 0}")),
            Field("zero", "action", setter=lambda: self.scpi.write("CAL:ZERO")),
        ]

    def signals(self):
        return self._field_signals()

    def capabilities(self):
        return self._field_capabilities()
```

That gives signals `pressure`, `units`, `heater` and commands `set_units`,
`set_heater`, `zero`.

- `kind`: `"number"`, `"bool"`, `"enum"`, `"action"`. `access`: `"r"`, `"w"`, `"rw"`.
- A getter makes it polled; setter-only reads the last write. Every write is
  read back through the getter and raises if it didn't take. A readable field
  without a getter needs `unreadable="why"`.
- Commands are `set_<name>` (actions keep their name), taking `enabled` for a
  bool, else `value`.
- `EnumOption(token, code, label="")`: the setter gets `token`; the signal streams `code`.
- Never switch a mode inside a setter; declare `when=`.

| Field key | Use |
|---|---|
| `lo=`, `hi=` | bounds for a number, validated on write |
| `when={"mode": "CC"}` | only in these modes; otherwise reads n/a, writes refused |
| `inapplicable=fn` | zero-arg callable returning a reason or `None`, from cached state |
| `resets=("range", "nplc")` | settings this write reprograms; the rack re-reads and restores them |
| `confirm="why"` | the app asks before running it; `False` never asks |
| `timeout_s=60` | a command that runs past the 10 s default |
| `safe=…` | the value every shutdown writes, for an actuator that isn't an `enabled` switch |
| `group="decode"` | out of the catalog and telemetry; reachable by path and `guppi catalog DEV --all` |
| `param_key="current"` | write parameter name instead of `value`/`enabled` |
| `scale=1e-3`, `offset=` | convert raw units: `natural = raw * scale + offset` |

| Class attribute | Use |
|---|---|
| `default_rate_hz` | poll rate when the config sets no `rate_hz` |
| `setup_order` | the order mode-dependent settings must be written in |
| `idn_defers_to = ("OtherDriver",)` | let a fuller driver claim the same instrument |
| `error_query = "SYST:ERR?"` | check every write against the error queue |
| `actuator_class = "environment"` | heaters, chambers, gas flow: held through a normal run end, safe on abort |

A part that resets while the link stays up: call `self.state_lost("why")` and the rack restores the last commanded state.

## Write a raw `Device`

When `Field` doesn't fit, override:

| Method | Purpose |
|---|---|
| `signals()` | list of `DeviceSignal`; the path is `{device_id}.{name}` |
| `measure(name)` | one value |
| `read_all()` | every value in one round-trip; the per-tick hot path |
| `read_all_timed()` | each value with its own timestamp |
| `drain()` | batches from a self-clocking source (CAN, DAQ) |
| `attach_media(emit)` | a camera: call `emit(ts, jpeg_bytes)` per frame |
| `capabilities()` / `invoke(name, params)` | commands, as `DeviceCapability` with a JSON schema per parameter |
| `on_reconnect()` | custom recovery; called after any failed read |
| `validate_config(cfg)` | classmethod; reject bad config at check time |

### Signal options

| `DeviceSignal` key | Values |
|---|---|
| `signal_type` | `"digital"`, `"output"`, `"bool"`, `"boolean"`, `"state"`: on/off (a toggle when writable); `"string"`, `"text"`: text; else analog |
| `direction` | `"in"` (default, read-only), `"out"` or `"bidir"` to allow control |
| `min`, `max` | bounds |
| `field_kind`, `options` | `"bool"` or `"enum"` with `EnumOption`s |
| `string_kind` | text: `"state"` (holds), `"event"` (default, an instant), `"log"` (scrolling list) |
| `read` | `Read.POLLED` (default), `Read.SETTER_OWNED` (last write), `Read.ON_DEMAND` (not streamed) |

### Failures and reconnects

Raise when the hardware is unreachable (`{}` counts as healthy). After 5
failed reads in a row the device retries with backoff, 2 s up to 30 s. The first
good read re-runs `__enter__`: put connect-time setup there, safe to repeat,
and never energize in it.

### Commands and dashboard controls

Every `param_schema` key is required unless its spec sets `"optional": True`.
A signal gets a dashboard control when a capability matches its name (dotted
names pair on the leaf: `1.output` with `1.set_output`):

| Signal | Capability | Control | Params |
|---|---|---|---|
| digital `X`, `out`/`bidir` | `set_X` | toggle | `{"enabled": bool}` |
| analog `foo_setpoint`, `out`/`bidir` | `set_foo` | number | `{"value": number}` |
| enum `mode` | `set_mode` | dropdown | `{"value": "<token>"}` |

Mark any command that puts out energy, matter or motion `energizing=True`.
Shutdown sends an `enabled` switch `{"enabled": False}`; other actuators
declare `safe_params=` (or `Field(safe=…)`). Abort from the dashboard to
confirm it turns off.

## Connect to the instrument

**Rack-managed:** add a [`connection:`](rig-config.md#connection) block; the
rack passes a thread-safe `ScpiCodec` as the first `__init__` argument. Raw TCP
is `TCPIP0::<ip>::5025::SOCKET`; serial ASCII:

```yaml
connection:
  type: visa
  address: "ASRL/dev/serial/by-id/usb-Acme-if00::INSTR"
  baud_rate: 19200
  read_termination: "\r"
  write_termination: "\r"
```

**Driver-owned** (CAN, HTTP, vendor libraries): omit `connection:` and open the link in `connect()`:

```python
import serial

from devices.core.device import Device, DeviceCapability, DeviceSignal


class BuckEval(Device):
    category = "dut"

    def __init__(self, port: str, baud: int = 115200):
        self.port, self.baud, self.ser = port, baud, None

    def connect(self):
        self.ser = serial.Serial(self.port, self.baud, timeout=1.0)

    def disconnect(self):
        if self.ser:
            self.ser.close()

    def __enter__(self):
        self._cmd("EN 0")                # safe state on every connect
        return self

    def _cmd(self, line: str) -> str:
        self.ser.write(f"{line}\n".encode())
        return self.ser.readline().decode().strip()

    def signals(self):
        return [DeviceSignal(name="enable", signal_type="output", direction="bidir")]

    def measure(self, name):
        return float(self._cmd("EN?")) if name == "enable" else None

    def capabilities(self):
        return [DeviceCapability(name="set_enable",
                                 param_schema={"enabled": {"type": "boolean"}},
                                 energizing=True)]

    def invoke(self, name, params):
        if name != "set_enable":
            raise ValueError(f"unknown capability {name!r}")
        self._cmd(f"EN {1 if params['enabled'] else 0}")
```

Other entry keys (`port: /dev/serial/by-id/…`) reach `__init__` by name, with
YAML types (`0x74` is an int, `"0x74"` a string). `guppi rack config check`
flags unknown keys.

### Pin serial ports

`/dev/ttyACM0` follows plug order; pin a stable name:

| Platform | Use |
|---|---|
| Linux | `/dev/serial/by-id/…` from `ls -l /dev/serial/by-id/`; `/dev/serial/by-path/…` if the board has no serial number |
| macOS, Windows | `hwgrep://SER=E6614103E7`; add `&n=0` or `&n=1` for a board with two ports |

`python -m serial.tools.list_ports -v` shows each `SER=`.

### Thread safety

Drivers run on several threads: wrap multi-step operations in
`with self.scpi.transaction():`. The codec also has `query_bytes()`/`read_bytes()`
for binary blocks, `clear()` to resynchronize, and `control_timeout(2.0)` (a
context manager) to fail a hung read fast.

### Self-describing DUTs

A board that reports its own signals at runtime takes `discover: true` and
`role: dut` in config; set `sampling = Sampling.PUSH` if async messages fill the driver's cache.

## Dependencies and packaging

Install libraries into the rack's environment (`pyserial` and `pyvisa` ship
with it). Declare optional ones so a missing one is named at load, and don't
wrap real imports in `try/except`:

```python
requires = (("uldaq", "daq"),)   # (module, extra[, shared_library])
```

Users then run `guppi rack deps install daq` ([extras](install.md#drivers-that-need-extra-dependencies)).

A multi-file driver must be a package directory; point `drivers:` at it and import siblings relatively:

```
my-board-driver/
  __init__.py        # from .protocol import ...; class MyBoard(Device): ...
  protocol.py
```

### Distribute a driver

Publish a pip package with a `guppi.drivers` entry point:

```toml
[project]
name = "guppi-driver-acme"
dependencies = ["guppi-rack"]

[project.entry-points."guppi.drivers"]
AcmePSU = "guppi_driver_acme:AcmePSU"   # name = the `type:` in config
```

Install it into the rack's environment; no `drivers:` entry needed.

## Log from a driver

`logging.getLogger(__name__)` at INFO and above lands on `<device_id>.log`
beside its readings (a data view, or `guppi query meter1.log --since 1h`);
DEBUG goes to `~/.guppi/logs/rack.log`. Don't name a signal `log`.

## Verify on hardware

Check each signal shows live values; if the device doesn't construct, check
`type:` matches `device_type`. Then stop the rack and walk every setting on the
real unit, from a source checkout:

```
python -m devices.verify --device meter1
```

It changes, reads back and restores every setting, with outputs off, and
reports what the firmware lacks, rounds or ignores.

## Next steps

- [Configuring your rig](rig-config.md): device entries, ids and safety limits.
- [Scripts on the rig](scripts.md): a script as a device, no driver.
- [Writing tests](openhtf-authoring-guide.md): drive your device from a test.
- [Request an instrument](https://github.com/ezzatisawesome/guppi/issues/new?template=instrument-request.yml): send its `*IDN?` string.

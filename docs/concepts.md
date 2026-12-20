# Concepts

The words the app, the CLI and these docs use. Look a word up here when a page
uses one you don't know.

## How the pieces fit

A **rig** is one test setup: a computer (the **rig's box**) with your
instruments and the device you're testing (the **DUT**) wired to it. Any
computer can be the rig's box, your laptop too. On it, the **rack** program
talks to the instruments. The **hub**, on the rig's box or in Guppi
Cloud, stores what they report, your pages and your runs. In the app you
watch **readings**, change settings and run **tests**, on **pages** such
as dashboards and data views. Each time a test runs, Guppi keeps a **run**:
its result (pass, fail or error) and every value it measured.

## Every term

<!-- gen:concepts -->
### Things on a rig

| Term | Means |
| --- | --- |
| **rig** | One test setup with a name (Condor): the rig's box running Guppi plus the instruments and DUTs wired to it. |
| **rig's box** | The machine the instruments plug into and Guppi runs on: a Pi, a PC, a Mac, or your laptop. |
| **rack** | The Guppi program on the rig's box that drives the instruments. |
| **hub** | The server that stores pages, runs and history, which the app, CLI and AI apps talk to. |
| **device** | Anything on the rig with an id (`psu1`): an instrument, a DUT or a camera listed under `devices:` in the rig config, or a script that made itself one. |
| **instrument** | A device that is test equipment: a power supply, electronic load, oscilloscope (scope), data acquisition unit (DAQ) or solar array simulator (SAS). |
| **DUT** | The device under test: the product or board you're testing. |
| **workspace** | The rig's folder of files on the rig's box (`~/guppi-workspace`). |
| **signal** | One value a device reports or takes, named by its path (`psu1.1.voltage`): a device id, a channel, a name. |
| **channel** | One numbered output or input on an instrument: output 1 of a supply is the `1` in `psu1.1.voltage`. |
| **reading** | A signal the instrument measures and you can't set, such as `psu1.1.voltage`. |
| **setpoint** | The value you asked for, as the instrument reports it back, such as `psu1.1.voltage_setpoint`. |
| **command** | What changes a setting or makes an instrument act, such as `psu1.1.set_voltage` or a scope's `run`. |

### Pages and the Folders panel

| Term | Means |
| --- | --- |
| **page** | The umbrella term for a dashboard, data view or doc. |
| **dashboard** | A live page with blocks, readouts and controls (`dashboards/*.json`). |
| **block** | One piece of a dashboard: a number, a graph, a switch, a button, or a container that holds others. |
| **data view** | A page for looking back at stored history (`data-views/*.json`). |
| **doc** | A written page in markdown, such as a test report, a procedure (SOP) or a plan (`docs/*.md`). |
| **board** | A physical circuit board, and its KiCad layout. |
| **PCB** | The item in the Folders panel that holds a board's layout and its probe map. |
| **folder** | Holds pages, tests, recordings and PCBs. |
| **Trash** | Where items in the Folders panel go when they're removed and can still be restored for 30 days. |

### Tests and what they produce

| Term | Means |
| --- | --- |
| **test** | A Python script in the workspace's `tests/` that measures the DUT and checks each value against limits; it uses the OpenHTF test library. |
| **plug** | The name a test uses for a device. |
| **phase** | One step of a test: a Python function with its measurements. |
| **measurement** | A value a test records against limits; outside them, the phase and the run fail. |
| **sequence** | The script behind a dashboard button: steps that drive devices the rig already has; each press is kept as a run with a result but no measured limits. |
| **run** | One time a test ran: its result, measurements, log and the time it covers. |
| **recording** | A stretch of readings stored without a test. |
| **capture** | What an instrument hands back on request: a scope waveform or a screenshot. |
| **artifact** | A file kept with a run or rig, such as a capture or an uploaded file. |
| **result** | Pass, fail or error on a run. |
<!-- /gen:concepts -->

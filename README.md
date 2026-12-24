# Dino Game for Arduino MKR Vidor 4000

A game inspired by the Chrome Dino, running on the Intel Cyclone 10 LP FPGA of the Arduino MKR Vidor 4000, with HDMI video output and a PS4 controller.

This is an unofficial project: it is not affiliated with or endorsed by Google or the Chromium project.

## Features

- Game logic and graphics entirely on the FPGA, at 640×480
- Jump, duck and fast drop
- Small and large cacti, single or in groups, and pterodactyls at three heights
- Increasing speed, score and high score (kept until power-off)
- Night mode with moon and stars every 700 points

## Hardware

- Arduino MKR Vidor 4000
- HDMI monitor
- PS4 DualShock 4 controller, connected with a USB cable
- USB OTG Y adapter

## Controls

| Button | Action |
|---|---|
| X | Start, jump, restart after Game Over |
| D-pad down | Duck; while in the air, drop faster |

## Repository structure

```text
.github/workflows/   build with GitHub Actions
arduino/             024_vidor4_chrome_dino.ino (PS4 controller)
fpga/                SystemVerilog sources, sprites and preparation script
```

The Arduino reads the controller and sends commands to the FPGA on signals D0 (start), D1 (jump) and D2 (duck), all active low.

## Building

The build uses Quartus Prime Lite 18.1 and the [VidorBitstream](https://github.com/cemar-dev/VidorBitstream) fork (`release` branch).

The **Compile Chrome Dino for MKR VIDOR 4000** workflow is started manually from the *Actions* tab. It downloads Quartus from a private repository using the `BUILD_TOOLS_TOKEN` secret. If you fork this project, adapt that step to use your own access to Quartus, in compliance with the Intel license.

When the run finishes, the `chrome-dino-vidor-build` artifact contains the bitstream, the Arduino library and the Quartus reports. Check the `.sta.rpt` report for negative slack.

## Installation

1. In the Arduino IDE, install support for SAMD boards and the **USB Host Library SAMD** library (it provides `PS4USB.h`).
2. Extract `MKRVIDOR4000_template_mbox_Arduino_Library.zip` and copy the `MKRVIDOR4000_template_mbox` folder (inside `distrib`) into your Arduino `libraries` folder.
3. The library is named `VidorBaseMbox`: remove or move any other version with the same name, otherwise the game might not be loaded.
4. Open the sketch in `arduino/`, select **Arduino MKR Vidor 4000** and upload it.
5. Connect the HDMI monitor and the controller, then press X.

## Use of artificial intelligence

This project was built with the help of artificial intelligence.

## License

This project is distributed under the [GNU GPL v3](LICENSE) license. For third-party materials, see [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

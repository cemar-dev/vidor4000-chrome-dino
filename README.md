# Chrome Dino – Arduino MKR Vidor 4000

Progetto di un gioco ispirato a Chrome Dino, realizzato con Arduino MKR Vidor 4000 e FPGA Intel Cyclone 10.

## Struttura del repository

```text
vidor4000-chrome-dino/
│
├── README.md
│
├── arduino/
│   └── sketch_chrome_dino.ino
│
└── fpga/
    ├── chrome_dino_top.sv
    ├── dino_game.sv
    ├── video_pattern.sv
    └── ...
```

## Componenti del progetto

- **Arduino:** gestisce il controller PS4 collegato via USB e la comunicazione con la FPGA.
- **FPGA:** gestisce la logica di gioco, i movimenti del T-Rex, gli ostacoli, le collisioni e la generazione del video HDMI.
- **Controller:** DualShock 4 (PS4) collegato via cavo USB tramite adattatore OTG a Y.

## Organizzazione del codice

- `arduino/`: contiene lo sketch Arduino e il codice per la gestione del controller e la comunicazione con la FPGA.
- `fpga/`: contiene i sorgenti SystemVerilog relativi alla logica di gioco e alla grafica.

## Hardware

- Arduino MKR Vidor 4000
- Monitor HDMI
- Controller PS4 DualShock 4
- Collegamento USB tramite adattatore OTG a Y

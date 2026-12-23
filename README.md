# Dino Game per Arduino MKR Vidor 4000

Gioco ispirato al Dino di Chrome, eseguito sull'FPGA Intel Cyclone 10 LP dell'Arduino MKR Vidor 4000, con uscita video HDMI e controller PS4.

Progetto non ufficiale: non è affiliato né approvato da Google o dal progetto Chromium.

## Funzionalità

- Logica di gioco e grafica interamente su FPGA, a 640×480
- Salto, abbassamento e caduta veloce
- Cactus piccoli e grandi, singoli o in gruppo, e pterodattili a tre altezze
- Velocità crescente, punteggio e record (fino allo spegnimento)
- Modalità notte con luna e stelle ogni 700 punti

## Hardware

- Arduino MKR Vidor 4000
- Monitor HDMI
- Controller PS4 DualShock 4 collegato via cavo USB
- Adattatore USB OTG a Y

## Comandi

| Tasto | Azione |
|---|---|
| X | Avvia, salta, ricomincia dopo il Game Over |
| Freccia giù | Abbassa il T-Rex; in aria accelera la caduta |

## Struttura del repository

```text
.github/workflows/   compilazione con GitHub Actions
arduino/             024_vidor4_chrome_dino.ino (controller PS4)
fpga/                sorgenti SystemVerilog, sprite e script di preparazione
```

L'Arduino legge il controller e invia i comandi all'FPGA sui segnali D0 (avvio), D1 (salto) e D2 (abbassamento), attivi bassi.

## Compilazione

La compilazione usa Quartus Prime Lite 18.1 e il fork [VidorBitstream](https://github.com/cemar-dev/VidorBitstream) (ramo `release`).

Il workflow **Compile Chrome Dino for MKR VIDOR 4000** si avvia a mano dalla scheda *Actions*. Scarica Quartus da un repository privato tramite il segreto `BUILD_TOOLS_TOKEN`: chi fa un fork deve adattare quel passaggio con un proprio accesso a Quartus, nel rispetto della licenza Intel.

Al termine, l'artefatto `chrome-dino-vidor-build` contiene il bitstream, la libreria Arduino e i report di Quartus. Controllare nel report `.sta.rpt` che non ci siano slack negativi.

## Installazione

1. Nell'IDE Arduino installare il supporto per le schede SAMD e la libreria **USB Host Library SAMD** (fornisce `PS4USB.h`).
2. Estrarre `MKRVIDOR4000_template_mbox_Arduino_Library.zip` e copiare la cartella `MKRVIDOR4000_template_mbox` (dentro `distrib`) nella cartella `libraries` di Arduino.
3. La libreria si chiama `VidorBaseMbox`: rimuovere o spostare altre versioni con lo stesso nome, altrimenti il gioco potrebbe non essere caricato.
4. Aprire lo sketch in `arduino/`, selezionare **Arduino MKR Vidor 4000** e caricarlo.
5. Collegare il monitor HDMI e il controller, poi premere X.

## Uso dell'intelligenza artificiale

Questo progetto è stato costruito con l'aiuto dell'intelligenza artificiale.

## Licenza

Il progetto è distribuito con licenza [GNU GPL v3](LICENSE). Per i materiali di terze parti vedere [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

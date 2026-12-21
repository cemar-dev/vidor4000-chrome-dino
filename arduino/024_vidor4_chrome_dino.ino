
#include <VidorBaseMbox.h>
#include <PS4USB.h>

// Controller PS4 USB
USBHost usbHost;
PS4USB PS4(&usbHost);

// Pin FPGA
const int FPGA_START_PIN = 0;  // D0: avvio partita
const int FPGA_JUMP_PIN  = 1;  // D1: salto
const int FPGA_DUCK_PIN  = 2;  // D2: abbassamento T-Rex

// Durata impulsi
const unsigned long PULSE_MS = 60;

unsigned long startPulseUntil = 0;
unsigned long jumpPulseUntil = 0;

bool previousConnection = false;
bool gameStarted = false;

void setup() {

    // Inizializzazione FPGA
    if (!FPGA.begin()) {
        while (1) {
        }
    }

    // Rilascia D0 dal controllo del PIO FPGA
    FPGA.pinMode(FPGA_START_PIN, INPUT);

    // D0 normalmente HIGH
    digitalWrite(FPGA_START_PIN, HIGH);
    pinMode(FPGA_START_PIN, OUTPUT);

    // Rilascia D1 dal controllo del PIO FPGA
    FPGA.pinMode(FPGA_JUMP_PIN, INPUT);

    // D1 normalmente HIGH
    digitalWrite(FPGA_JUMP_PIN, HIGH);
    pinMode(FPGA_JUMP_PIN, OUTPUT);

    // Rilascia D2 dal controllo del PIO FPGA
    FPGA.pinMode(FPGA_DUCK_PIN, INPUT);

    // D2 normalmente HIGH
    digitalWrite(FPGA_DUCK_PIN, HIGH);
    pinMode(FPGA_DUCK_PIN, OUTPUT);

    // Inizializzazione USB Host
    if (usbHost.Init() == -1) {
        while (1) {
        }
    }
}

void loop() {

    // Aggiornamento USB
    usbHost.Task();

    // Stato connessione controller
    bool connected = PS4.connected();

    if (connected != previousConnection) {
        previousConnection = connected;

        if (connected) {
            PS4.setLed(Green);
        }
    }

    // Pressione pulsante X
    if (connected && PS4.getButtonClick(CROSS)) {

        if (!gameStarted) {

            // Prima pressione: avvio partita su D0
            digitalWrite(FPGA_START_PIN, LOW);
            startPulseUntil = millis() + PULSE_MS;

            gameStarted = true;

        } else {

            // Pressioni successive: salto o riavvio dopo Game Over
            digitalWrite(FPGA_JUMP_PIN, LOW);
            jumpPulseUntil = millis() + PULSE_MS;
        }

        PS4.setLed(Blue);
    }

    // Abbassamento T-Rex: D-pad verso il basso
    // D2 LOW mentre DOWN è premuto, HIGH al rilascio
    if (connected && PS4.getButtonPress(DOWN)) {
        digitalWrite(FPGA_DUCK_PIN, LOW);
    } else {
        digitalWrite(FPGA_DUCK_PIN, HIGH);
    }

    // Fine impulso START
    if (startPulseUntil != 0 &&
        (long)(millis() - startPulseUntil) >= 0) {

        digitalWrite(FPGA_START_PIN, HIGH);
        startPulseUntil = 0;
    }

    // Fine impulso JUMP
    if (jumpPulseUntil != 0 &&
        (long)(millis() - jumpPulseUntil) >= 0) {

        digitalWrite(FPGA_JUMP_PIN, HIGH);
        jumpPulseUntil = 0;
    }

    // LED verde quando non ci sono impulsi attivi
    if (connected &&
        startPulseUntil == 0 &&
        jumpPulseUntil == 0) {

        PS4.setLed(Green);
    }
}

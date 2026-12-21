
#!/usr/bin/env bash
set -euo pipefail

ROOT="$GITHUB_WORKSPACE"
VIDOR="$RUNNER_TEMP/VidorBitstream"
PROJECT="$VIDOR/projects/MKRVIDOR4000_template_mbox"

echo "Download del fork VidorBitstream"

git clone --depth 1 --branch release \
  https://github.com/cemar-dev/VidorBitstream.git \
  "$VIDOR"

echo "Verifica struttura progetto"

test -d "$PROJECT/rtl"
test -f "$PROJECT/rtl/MKRVIDOR4000_template_mbox_top.v"
test -f "$PROJECT/project/MKRVIDOR4000_template_mbox_lite.qsf"

echo "Copia moduli video"

cp "$ROOT"/fpga/*.sv "$PROJECT/rtl/"
cp "$ROOT"/fpga/*.svh "$PROJECT/rtl/"

echo "Integrazione HDMI e comandi controller"

python3 - "$PROJECT/rtl/MKRVIDOR4000_template_mbox_top.v" <<'PY'
import sys
from pathlib import Path

p = Path(sys.argv[1])
s = p.read_text()

marker = "endmodule"

instance = """
// Chrome Dino HDMI video engine
chrome_dino_top dino_video (
    .iCLK       (wCLK24),
    .iRESETn    (rRESETCNT[5]),
    .iHDMI_HPD  (iHDMI_HPD),

    // D0: avvio partita dal controller DS4
    .game_start (bMKR_D[0]),

    // D1: salto del dinosauro
    .game_jump  (bMKR_D[1]),

    // D2: abbassamento del dinosauro
    .game_duck  (bMKR_D[2]),

    .oHDMI_TX   (oHDMI_TX),
    .oHDMI_CLK  (oHDMI_CLK),
    .bHDMI_SCL  (bHDMI_SCL),
    .bHDMI_SDA  (bHDMI_SDA)
);

"""

if "chrome_dino_top dino_video" in s:
    raise SystemExit("Motore video già presente")

if s.count(marker) != 1:
    raise SystemExit("Top-level non riconosciuto")

s = s.replace(marker, instance + marker)
p.write_text(s)
PY

echo "Aggiunta sorgenti video al progetto Quartus"

QSF="$PROJECT/project/MKRVIDOR4000_template_mbox_lite.qsf"

cat >> "$QSF" <<'EOF'

set_global_assignment -name SYSTEMVERILOG_FILE ../rtl/chrome_dino_top.sv
set_global_assignment -name SYSTEMVERILOG_FILE ../rtl/video_pll.sv
set_global_assignment -name SYSTEMVERILOG_FILE ../rtl/tmds_encoder.sv
set_global_assignment -name SYSTEMVERILOG_FILE ../rtl/video_timing.sv
set_global_assignment -name SYSTEMVERILOG_FILE ../rtl/video_pattern.sv
set_global_assignment -name SYSTEMVERILOG_FILE ../rtl/hdmi_tx.sv
set_global_assignment -name SYSTEMVERILOG_FILE ../rtl/dino_game.sv

# Pull-up ingressi controller
set_instance_assignment -name WEAK_PULL_UP_RESISTOR ON -to {bMKR_D[0]}
set_instance_assignment -name WEAK_PULL_UP_RESISTOR ON -to {bMKR_D[1]}
set_instance_assignment -name WEAK_PULL_UP_RESISTOR ON -to {bMKR_D[2]}
EOF

echo "Integrazione Vidor completata"

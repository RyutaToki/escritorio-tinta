#!/usr/bin/env bash
# Steam con el aspecto de Tinta: instala el tema de Millennium «Tinta» y lo activa.
# Requiere Millennium (tema/apps/steam/instalar-millennium.sh). Cierra Steam si está abierto y lo vuelve a abrir.
set -euo pipefail
cd "$(dirname "$0")"
TEMAS="$HOME/.local/share/Steam/millennium/themes"
CFG="$HOME/.config/millennium/config.json"
[ -e /usr/lib/millennium/libmillennium_x64.so ] || { echo "Falta Millennium: ejecuta tema/apps/steam/instalar-millennium.sh"; exit 1; }

abierto=0
if pgrep -x steam >/dev/null; then
  abierto=1; steam -shutdown >/dev/null 2>&1 || true
  for i in $(seq 1 40); do pgrep -x steam >/dev/null || break; sleep 1; done
fi
mkdir -p "$TEMAS"; rm -rf "$TEMAS/Tinta"; cp -r Tinta "$TEMAS/Tinta"

# Millennium crea su config en el primer arranque de Steam
if [ ! -f "$CFG" ]; then
  echo "Primer arranque de Steam con Millennium para crear su configuración..."
  setsid steam >/dev/null 2>&1 &
  for i in $(seq 1 90); do [ -f "$CFG" ] && break; sleep 1; done
  sleep 5; steam -shutdown >/dev/null 2>&1 || true
  for i in $(seq 1 40); do pgrep -x steam >/dev/null || break; sleep 1; done
fi
python3 -I - "$CFG" <<'EOF'
import json, sys
p = sys.argv[1]; d = json.load(open(p))
d.setdefault("themes", {})["activeTheme"] = "Tinta"
json.dump(d, open(p, "w"), indent=2)
EOF
echo "Tema Tinta activado en Steam."
[ "$abierto" = 1 ] && { setsid steam >/dev/null 2>&1 & }
exit 0

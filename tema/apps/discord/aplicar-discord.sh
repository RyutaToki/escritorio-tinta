#!/usr/bin/env bash
# Instala el tema Tinta en Vesktop (Discord con Vencord) y lo deja activado.
# Uso: aplicar-discord.sh   (con Vesktop cerrado: guarda los ajustes al salir y pisaría los cambios;
#      la transparencia de la ventana solo se aplica al arrancar)
set -euo pipefail

aqui="$(cd "$(dirname "$0")" && pwd)"
conf="${XDG_CONFIG_HOME:-$HOME/.config}/vesktop"
tema="Tinta.theme.css"

mkdir -p "$conf/themes" "$conf/settings"
install -m644 "$aqui/$tema" "$conf/themes/$tema"

python3 - "$conf/settings/settings.json" "$tema" <<'PY'
import json, sys, os
ruta, tema = sys.argv[1], sys.argv[2]
try:
    with open(ruta) as f:
        s = json.load(f)
except (FileNotFoundError, json.JSONDecodeError):
    s = {}
temas = s.get("enabledThemes", [])
if tema not in temas:
    temas.append(tema)
s["enabledThemes"] = temas
s["useQuickCss"] = s.get("useQuickCss", True)
# Ventana transparente: el tema pone el cristal y Better Blur DX (KWin) desenfoca detrás
s["transparent"] = True
tmp = ruta + ".tmp"
with open(tmp, "w") as f:
    json.dump(s, f, indent=4)
os.replace(tmp, ruta)
PY

echo "Tema $tema instalado y activado en $conf"
pgrep -x vesktop >/dev/null && echo "Vesktop está abierto: reinícialo (o recarga con Ctrl+R) para verlo." || true

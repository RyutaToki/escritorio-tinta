#!/usr/bin/env bash
# F8 alterna la salida de sonido entre los altavoces y los cascos (y mueve lo que esté sonando).
# Los nombres de las salidas están al principio de cambiar-audio: «pactl list sinks short» los muestra.
set -eu
cd "$(dirname "$0")"
mkdir -p ~/.local/bin ~/.local/share/applications
install -m755 cambiar-audio ~/.local/bin/cambiar-audio
sed "s|^Exec=.*|Exec=$HOME/.local/bin/cambiar-audio|" cambiar-audio.desktop > ~/.local/share/applications/cambiar-audio.desktop
kbuildsycoca6 >/dev/null 2>&1 || true
# En Plasma 6 escribir kglobalshortcutsrc no basta: el atajo se registra por D-Bus (16777271 = F8)
ID="['cambiar-audio.desktop','_launch','Cambiar salida de sonido','Cambiar salida de sonido']"
gdbus call --session --dest org.kde.kglobalaccel --object-path /kglobalaccel \
  --method org.kde.KGlobalAccel.doRegister "$ID" >/dev/null
gdbus call --session --dest org.kde.kglobalaccel --object-path /kglobalaccel \
  --method org.kde.KGlobalAccel.setForeignShortcutKeys "$ID" "[([16777271, 0, 0, 0],)]" >/dev/null
echo "cambiar-audio instalado (F8)."

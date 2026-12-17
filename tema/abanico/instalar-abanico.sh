#!/usr/bin/env bash
# Alt+Tab de Tinta («Abanico»): las ventanas a lo largo del anillo del reloj lateral, como las apps del menú Anillo.
set -eu
cd "$(dirname "$0")"
DESTINO="$HOME/.local/share/kwin/tabbox/org.tinta.abanico"
rm -rf "$DESTINO"; mkdir -p "$DESTINO/contents/ui"
cp metadata.json "$DESTINO/"
cp contents/ui/main.qml contents/ui/Abanico.js "$DESTINO/contents/ui/"
cp ../../plasmoides/_comun/Tema.js "$DESTINO/contents/ui/Tema.js"
kwriteconfig6 --file kwinrc --group TabBox --key LayoutName org.tinta.abanico
qdbus6 org.kde.KWin /KWin reconfigure >/dev/null 2>&1 || true
echo "Alt+Tab en abanico instalado."

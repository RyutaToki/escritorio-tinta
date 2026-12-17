#!/usr/bin/env bash
# Aviso de Tinta (volumen, brillo…) en el anillo del reloj: un módulo org.kde.plasma.workspace.osd propio que solo ve
# plasmashell (QML_IMPORT_PATH en un drop-in de su servicio). Para volver al aviso de Plasma: borrar el drop-in.
set -eu
cd "$(dirname "$0")"
DESTINO="$HOME/.local/share/tinta/qml/org/kde/plasma/workspace/osd"
mkdir -p "$DESTINO" ~/.config/systemd/user/plasma-plasmashell.service.d
cp -f org/kde/plasma/workspace/osd/{qmldir,Osd.qml,Osd.js} "$DESTINO/"
cp -f ../../plasmoides/_comun/Tema.js "$DESTINO/Tema.js"
printf '[Service]\nEnvironment=QML_IMPORT_PATH=%%h/.local/share/tinta/qml\n' \
  > ~/.config/systemd/user/plasma-plasmashell.service.d/tinta-osd.conf
systemctl --user daemon-reload
echo "Aviso en el anillo instalado (se ve tras reiniciar plasmashell)."

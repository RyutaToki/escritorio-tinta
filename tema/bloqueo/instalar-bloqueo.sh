#!/usr/bin/env bash
# Pantalla de bloqueo de Tinta: la de Plasma (copiada de la versión instalada, así sigue sus cambios) con el reloj
# cambiado por el anillo del reloj lateral, entero y en el centro (AnilloBloqueo.qml). En Plasma 6.8 el bloqueo sale del
# paquete de shell que diga PLASMA_DEFAULT_SHELL (si no, org.kde.plasma.desktop): Tinta instala uno, «org.tinta.desktop»,
# que solo trae el bloqueo, y da esa variable solo a KWin (que es quien lanza el bloqueo), no a plasmashell.
# Se nota a partir del siguiente inicio de sesión. Para volver al de Plasma: borrar el drop-in de KWin.
# Si un día no se puede adaptar, se queda el bloqueo de Plasma (y si el QML fallase, kscreenlocker usa el suyo).
set -eu
cd "$(dirname "$0")"
ORIGEN=/usr/share/plasma/shells/org.kde.plasma.desktop/contents/lockscreen
PAQUETE="$HOME/.local/share/plasma/shells/org.tinta.desktop"
[ -f "$ORIGEN/LockScreenUi.qml" ] || { echo "AVISO: no está el bloqueo de Plasma en $ORIGEN; se deja el de Plasma"; exit 0; }

TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/contents/lockscreen"
cp -r "$ORIGEN"/. "$TMP/contents/lockscreen/"
cp AnilloBloqueo.qml Bloqueo.js "$TMP/contents/lockscreen/"
cp ../../plasmoides/_comun/Tema.js "$TMP/contents/lockscreen/Tema.js"
if ! python3 -I adaptar-bloqueo.py "$TMP/contents/lockscreen/LockScreenUi.qml"; then
  echo "AVISO: el bloqueo de esta versión de Plasma no se pudo adaptar; se deja el de Plasma"; exit 0
fi
cat > "$TMP/metadata.json" <<'EOF'
{
    "KPackageStructure": "Plasma/Shell",
    "KPlugin": {
        "Id": "org.tinta.desktop",
        "Name": "Tinta",
        "Description": "Tinta: solo la pantalla de bloqueo, con el anillo del reloj",
        "License": "GPL-2.0-or-later"
    },
    "X-Plasma-APIVersion": "2"
}
EOF
rm -rf "$PAQUETE"; mkdir -p "$(dirname "$PAQUETE")"; mv "$TMP" "$PAQUETE"; trap - EXIT
mkdir -p ~/.config/systemd/user/plasma-kwin_wayland.service.d
printf '[Service]\nEnvironment=PLASMA_DEFAULT_SHELL=org.tinta.desktop\n' \
  > ~/.config/systemd/user/plasma-kwin_wayland.service.d/tinta-bloqueo.conf
systemctl --user daemon-reload
echo "Bloqueo de Tinta instalado (se verá desde el próximo inicio de sesión; pruébalo ya con"
echo "  /usr/lib/kscreenlocker_greet --testing --shell org.tinta.desktop )."

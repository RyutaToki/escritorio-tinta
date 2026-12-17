#!/usr/bin/env bash
# Pantalla de bloqueo de Tinta: la de Plasma (copiada de la versión instalada, así sigue sus cambios) con el reloj
# cambiado por el anillo del reloj lateral, entero y en el centro (AnilloBloqueo.qml). En Plasma 6.8 el bloqueo sale del
# paquete de shell que diga PLASMA_DEFAULT_SHELL (si no, org.kde.plasma.desktop): Tinta instala uno, «org.tinta.desktop»,
# que solo trae el bloqueo, y da esa variable solo a KWin (que es quien lanza el bloqueo), no a plasmashell.
# Se nota a partir del siguiente inicio de sesión. Para volver al de Plasma: borrar el drop-in de KWin.
# Si un día no se puede adaptar, se queda el bloqueo de Plasma (y si el QML fallase, kscreenlocker usa el suyo).
# Al actualizar Plasma la copia se quedaría vieja: por eso el instalador se guarda a sí mismo en
# ~/.local/share/tinta/bloqueo y el servicio tinta-bloqueo-al-dia lo repite al iniciar sesión (--si-cambia) cuando
# cambia el bloqueo de Plasma.
set -eu
cd "$(dirname "$(realpath "$0")")"
ORIGEN=/usr/share/plasma/shells/org.kde.plasma.desktop/contents/lockscreen
PAQUETE="$HOME/.local/share/plasma/shells/org.tinta.desktop"
COPIA="$HOME/.local/share/tinta/bloqueo"
SELLO="$PAQUETE/.origen"
[ -f "$ORIGEN/LockScreenUi.qml" ] || { echo "AVISO: no está el bloqueo de Plasma en $ORIGEN; se deja el de Plasma"; exit 0; }
huella() { (cd "$ORIGEN" && find . -type f -print0 | sort -z | xargs -0 sha256sum; cat "$COPIA"/*.qml "$COPIA"/*.js "$COPIA"/*.py) | sha256sum | cut -d' ' -f1; }
TEMA=../../plasmoides/_comun/Tema.js; [ -f "$TEMA" ] || TEMA=Tema.js

# Guardar este instalador (y lo que usa) fuera del repo, para el servicio
if [ "$(pwd)" != "$COPIA" ]; then
  mkdir -p "$COPIA"
  cp instalar-bloqueo.sh adaptar-bloqueo.py AnilloBloqueo.qml Bloqueo.js "$COPIA/"
  cp "$TEMA" "$COPIA/Tema.js"
fi
if [ "${1:-}" = --si-cambia ] && [ -f "$SELLO" ] && [ "$(cat "$SELLO")" = "$(huella)" ]; then exit 0; fi

TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/contents/lockscreen"
cp -r "$ORIGEN"/. "$TMP/contents/lockscreen/"
cp AnilloBloqueo.qml Bloqueo.js "$TMP/contents/lockscreen/"
cp "$TEMA" "$TMP/contents/lockscreen/Tema.js"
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
huella > "$TMP/.origen"
rm -rf "$PAQUETE"; mkdir -p "$(dirname "$PAQUETE")"; mv "$TMP" "$PAQUETE"; trap - EXIT
if [ "${1:-}" = --si-cambia ]; then echo "Bloqueo de Tinta puesto al día con el de Plasma."; exit 0; fi
mkdir -p ~/.config/systemd/user/plasma-kwin_wayland.service.d
cat > ~/.config/systemd/user/tinta-bloqueo-al-dia.service <<FIN
[Unit]
Description=Tinta: rehacer la pantalla de bloqueo si Plasma la ha actualizado

[Service]
Type=oneshot
ExecStart=$COPIA/instalar-bloqueo.sh --si-cambia

[Install]
WantedBy=default.target
FIN
printf '[Service]\nEnvironment=PLASMA_DEFAULT_SHELL=org.tinta.desktop\n' \
  > ~/.config/systemd/user/plasma-kwin_wayland.service.d/tinta-bloqueo.conf
systemctl --user daemon-reload
systemctl --user enable tinta-bloqueo-al-dia.service >/dev/null 2>&1 || true
echo "Bloqueo de Tinta instalado (se verá desde el próximo inicio de sesión; pruébalo ya con"
echo "  /usr/lib/kscreenlocker_greet --testing --shell org.tinta.desktop )."

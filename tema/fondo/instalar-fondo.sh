#!/usr/bin/env bash
# Fondo rotativo de Tinta: cada hora un fondo al azar de «~/Imágenes/Fondos de pantalla», el mismo a la vez en
# escritorio, pantalla de bloqueo e inicio de sesión, y una copia reducida para el cristal de los widgets.
# De día salen los «claro-…» y de noche el resto; tinta-fondo-momento.timer lo corrige cada 10 min al cambiar.
set -eu
cd "$(dirname "$0")"
mkdir -p ~/.local/bin ~/.config/systemd/user "$HOME/Imágenes/Fondos de pantalla"
install -m755 tinta-fondo-rotar tinta-fondo-seguir tinta-fondo-momento ~/.local/bin/
# tinta-fondo-seguir: si el fondo se cambia fuera de Tinta (ajustes de Plasma, Dolphin…), rehace las copias
cp -f tinta-fondo.service tinta-fondo.timer tinta-fondo-momento.service tinta-fondo-momento.timer tinta-fondo-seguir.service tinta-fondo-seguir.path ~/.config/systemd/user/
# El gestor de inicio de sesión no puede leer ~ (permisos 700): el fondo va a /var/lib/tinta-fondo, del usuario
sudo install -d -m755 -o "$USER" -g "$(id -gn)" /var/lib/tinta-fondo
# Primer fondo: si la carpeta está vacía se usa el de Tinta
if [ -z "$(find "$HOME/Imágenes/Fondos de pantalla" -maxdepth 1 -type f | head -1)" ] && [ -f "$HOME/Imágenes/Fondos/tinta-fondo.jpg" ]; then
  cp "$HOME/Imágenes/Fondos/tinta-fondo.jpg" "$HOME/Imágenes/Fondos de pantalla/"
fi
~/.local/bin/tinta-fondo-rotar || echo "AVISO: no hay fondos en «~/Imágenes/Fondos de pantalla»"
# Si el inicio de sesión ya tenía el fondo fijo de Tinta, pasa a la copia rotativa
[ -f /var/lib/tinta-fondo/fondo.jpg ] && grep -qs '^Image=file:///usr/share/wallpapers/tinta/' /etc/plasmalogin.conf && \
  sudo sed -i 's#^Image=.*#Image=file:///var/lib/tinta-fondo/fondo.jpg#; s#^PreviewImage=.*#PreviewImage=file:///var/lib/tinta-fondo/fondo.jpg#' /etc/plasmalogin.conf
systemctl --user daemon-reload
systemctl --user enable --now tinta-fondo.timer tinta-fondo-momento.timer tinta-fondo-seguir.path
echo "Fondo rotativo instalado (cambia cada hora, claros de día y oscuros de noche; «tinta-fondo-rotar <archivo>» pone uno concreto)."

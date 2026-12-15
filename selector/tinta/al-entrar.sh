#!/usr/bin/env bash
# Al entrar en Tinta: Konsole con el perfil Tinta y sin barras de herramientas, y fuera el RGB de ESTACIÓN.
P="$HOME/.local/share/escritorios"; T="$P/tinta"; R="$HOME/proyectos/escritorio-tinta/tema/konsole"
systemctl --user stop neongrid-rgb.service 2>/dev/null
# RGB de Tinta (perfil OpenRGB «Tinta»: ratón y teclado en naranja)
command -v openrgb >/dev/null && systemctl --user start --no-block tinta-rgb.service 2>/dev/null
# Gesto del touchpad para el panel de avisos (si está instalado)
systemctl --user start --no-block tinta-gesto.service 2>/dev/null
K="$HOME/.local/share/konsole"; mkdir -p "$K"
cp -f "$R/Tinta.profile" "$R/Claude.profile" "$R/Tinta.colorscheme" "$K/"
# Las barras de Konsole viven en ~/.local/state (fuera de los perfiles): se guarda la de fuera y se pone la de Tinta
E="$HOME/.local/state/konsolestaterc"
[ -f "$E" ] && cp -f "$E" "$T/fuera-konsolestaterc"
[ -f "$T/konsolestaterc" ] && cp -f "$T/konsolestaterc" "$E"
# Lanzador con el mismo id (el dock lo agrupa igual) que abre Konsole sin barras
A="$HOME/.local/share/applications"; mkdir -p "$A"
sed -E 's/^Exec=konsole( |$)/Exec=konsole --hide-toolbars\1/' /usr/share/applications/org.kde.konsole.desktop \
  | sed '1a X-Tinta=true' > "$A/org.kde.konsole.desktop"
# Botón de Claude del dock: Claude Code en la consola de Tinta
cp -f "$HOME/proyectos/escritorio-tinta/tema/tinta-claude.desktop" "$A/"
# Las pestañas abiertas pasan al perfil Tinta
for s in $(busctl --user list --no-legend | awk '/^org\.kde\.konsole-/{print $1}'); do
  for r in $(busctl --user tree --list "$s" | grep -E '^/Sessions/[0-9]+$'); do
    busctl --user call "$s" "$r" org.kde.konsole.Session setProfile s Tinta >/dev/null 2>&1
  done
done
# Todas las apps en oscuro: GTK/GNOME (gsettings no va en los perfiles) y el portal, que se lo dice a Firefox, Electron, Flatpak...
gsettings set org.gnome.desktop.interface color-scheme prefer-dark 2>/dev/null
gsettings set org.gnome.desktop.interface gtk-theme Breeze-Dark 2>/dev/null
gsettings set org.gnome.desktop.interface cursor-theme Bibata-Tinta 2>/dev/null
for f in "$HOME/.config/gtk-3.0/settings.ini" "$HOME/.config/gtk-4.0/settings.ini"; do
  kwriteconfig6 --file "$f" --group Settings --key gtk-application-prefer-dark-theme true
  kwriteconfig6 --file "$f" --group Settings --key gtk-theme-name Breeze-Dark
  kwriteconfig6 --file "$f" --group Settings --key gtk-cursor-theme-name Bibata-Tinta
done
systemctl --user restart plasma-xdg-desktop-portal-kde.service 2>/dev/null
# Firefox oscuro y con los colores de Tinta (se aplica al reabrirlo)
FF="$HOME/.config/mozilla/firefox"; PF=$(awk -F= '/^Default=/{print $2; exit}' "$FF/installs.ini" 2>/dev/null)
if [ -n "$PF" ] && [ -d "$FF/$PF" ]; then
  F="$HOME/proyectos/escritorio-tinta/tema/apps/firefox"
  [ -f "$FF/$PF/user.js" ] && ! grep -q 'escritorio Tinta' "$FF/$PF/user.js" && cp -f "$FF/$PF/user.js" "$T/fuera-firefox-user.js"
  cp -f "$F/user.js" "$FF/$PF/user.js"
  mkdir -p "$FF/$PF/chrome" && cp -f "$F/userChrome.css" "$F/userContent.css" "$FF/$PF/chrome/"
fi
# Thunderbird igual: oscuro y con los colores de Tinta (se aplica al reabrirlo)
TB="$HOME/.config/thunderbird"; PT=$(awk -F= '/^Default=/{print $2; exit}' "$TB/installs.ini" 2>/dev/null)
if [ -n "$PT" ] && [ -d "$TB/$PT" ]; then
  F="$HOME/proyectos/escritorio-tinta/tema/apps/thunderbird"
  [ -f "$TB/$PT/user.js" ] && ! grep -q 'escritorio Tinta' "$TB/$PT/user.js" && cp -f "$TB/$PT/user.js" "$T/fuera-thunderbird-user.js"
  cp -f "$F/user.js" "$TB/$PT/user.js"
  mkdir -p "$TB/$PT/chrome" && cp -f "$F/userChrome.css" "$TB/$PT/chrome/"
fi
# Pantalla de inicio de sesión del arranque con el aspecto de Tinta
"$HOME/proyectos/escritorio-tinta/tema/inicio-sesion.sh" tinta >/dev/null 2>&1
true

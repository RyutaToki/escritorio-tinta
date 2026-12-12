#!/usr/bin/env bash
# Pantalla de inicio de sesión del arranque (plasmalogin) con el aspecto de Tinta o de vuelta a ESTACIÓN.
#   inicio-sesion.sh tinta | estacion
# La primera vez guarda la configuración de ESTACIÓN en $G/.config/respaldo-estacion y /etc/plasmalogin.conf.estacion.
set -eu
cd "$(dirname "$0")"
G=/var/lib/plasmalogin
R=$G/.config/respaldo-estacion
S="sudo -n"
$S test -d "$R" || {
  $S mkdir -p "$R"
  for f in kdeglobals plasmarc kcminputrc; do $S cp -a "$G/.config/$f" "$R/" 2>/dev/null || true; done
  $S cp -a /etc/plasmalogin.conf /etc/plasmalogin.conf.estacion
}
case "${1:-}" in
tinta)
  # el greeter no puede leer ~: fondo, tema de Plasma, colores e iconos van a rutas suyas
  $S install -Dm644 "$HOME/Imágenes/Fondos/tinta-fondo.jpg" /usr/share/wallpapers/tinta/fondo.jpg
  $S rm -rf "$G/.local/share/plasma/desktoptheme/tinta" "$G/.local/share/icons/Tinta"
  $S mkdir -p "$G/.local/share/plasma/desktoptheme" "$G/.local/share/color-schemes" "$G/.local/share/icons"
  $S cp -a plasma-tinta "$G/.local/share/plasma/desktoptheme/tinta"
  $S cp -a iconos/Tinta "$G/.local/share/icons/Tinta"
  $S cp Tinta.colors "$G/.local/share/color-schemes/Tinta.colors"
  # kdeglobals: colores de Tinta + tipografía y acento del escritorio
  t=$(mktemp)
  cp Tinta.colors "$t"
  W="kwriteconfig6 --file $t"
  $W --group General --key ColorScheme Tinta
  $W --group General --key AccentColor "226,88,44"
  $W --group General --key font "Inter,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
  $W --group Icons --key Theme Tinta
  $W --group KDE --key AnimationDurationFactor 0.85
  $W --group KDE --key widgetStyle Breeze
  $S install -m600 -o plasmalogin -g plasmalogin "$t" "$G/.config/kdeglobals"
  printf '[Theme]\nname=tinta\n' > "$t"; $S install -m600 -o plasmalogin -g plasmalogin "$t" "$G/.config/plasmarc"
  printf '[Mouse]\ncursorSize=24\ncursorTheme=breeze_cursors\n' > "$t"; $S install -m644 -o plasmalogin -g plasmalogin "$t" "$G/.config/kcminputrc"
  rm -f "$t"
  $S chown -R plasmalogin:plasmalogin "$G/.local/share"
  # Con el fondo rotativo (tema/fondo/) el inicio de sesión usa la copia que deja tinta-fondo-rotar
  FL=/usr/share/wallpapers/tinta/fondo.jpg; [ -f /var/lib/tinta-fondo/fondo.jpg ] && FL=/var/lib/tinta-fondo/fondo.jpg
  $S sed -i "s#^Image=.*#Image=file://$FL#; s#^PreviewImage=.*#PreviewImage=file://$FL#" /etc/plasmalogin.conf
  ;;
estacion)
  for f in kdeglobals plasmarc kcminputrc; do $S test -e "$R/$f" && $S cp -a "$R/$f" "$G/.config/$f"; done
  $S cp -a /etc/plasmalogin.conf.estacion /etc/plasmalogin.conf
  ;;
*) echo "uso: $0 tinta|estacion"; exit 1 ;;
esac
echo "Inicio de sesión: ${1}"

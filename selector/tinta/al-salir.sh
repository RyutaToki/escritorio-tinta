#!/usr/bin/env bash
# Al salir de Tinta: deja Konsole como estaba fuera (barras, lanzador de serie).
P="$HOME/.local/share/escritorios"; T="$P/tinta"; E="$HOME/.local/state/konsolestaterc"
[ -f "$E" ] && cp -f "$E" "$T/konsolestaterc"
[ -f "$T/fuera-konsolestaterc" ] && cp -f "$T/fuera-konsolestaterc" "$E"
A="$HOME/.local/share/applications/org.kde.konsole.desktop"
grep -q '^X-Tinta=true' "$A" 2>/dev/null && rm -f "$A"
# Firefox: fuera las hojas de Tinta (sigue en oscuro)
FF="$HOME/.config/mozilla/firefox"; PF=$(awk -F= '/^Default=/{print $2; exit}' "$FF/installs.ini" 2>/dev/null)
if [ -n "$PF" ]; then
  for c in userChrome.css userContent.css; do grep -qs 'Tinta' "$FF/$PF/chrome/$c" && rm -f "$FF/$PF/chrome/$c"; done
  grep -qs 'escritorio Tinta' "$FF/$PF/user.js" && rm -f "$FF/$PF/user.js"
  [ -f "$T/fuera-firefox-user.js" ] && cp -f "$T/fuera-firefox-user.js" "$FF/$PF/user.js"
fi
"$HOME/proyectos/escritorio-tinta/tema/inicio-sesion.sh" estacion >/dev/null 2>&1
true

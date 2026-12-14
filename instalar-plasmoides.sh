#!/usr/bin/env bash
# Copia los componentes comunes en cada widget y los instala/actualiza con kpackagetool6.
cd "$(dirname "$0")/plasmoides"
for p in org.tinta.*; do
  rm -rf "$p/contents/ui/comun"; cp -r _comun "$p/contents/ui/comun"
  # Portátil: activa el modo ahorro de los widgets (ver Tema.js). TINTA_PORTATIL=0/1 lo fuerza.
  [ "${TINTA_PORTATIL:-$( [ "$(hostnamectl chassis 2>/dev/null)" = laptop ] && echo 1 || echo 0)}" = 1 ] \
    && sed -i 's/^var portatil = false/var portatil = true/' "$p/contents/ui/comun/Tema.js"
  kpackagetool6 -t Plasma/Applet -u "$p" >/dev/null 2>&1 || kpackagetool6 -t Plasma/Applet -i "$p"
  echo "✓ $p"
done

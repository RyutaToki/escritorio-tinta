#!/usr/bin/env bash
# Copia los componentes comunes en cada widget y los instala/actualiza con kpackagetool6.
cd "$(dirname "$0")/plasmoides"
for p in org.tinta.*; do
  rm -rf "$p/contents/ui/comun"; cp -r _comun "$p/contents/ui/comun"
  kpackagetool6 -t Plasma/Applet -u "$p" >/dev/null 2>&1 || kpackagetool6 -t Plasma/Applet -i "$p"
  echo "✓ $p"
done

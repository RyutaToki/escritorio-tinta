#!/usr/bin/env bash
# Tatakai con el aspecto de Tinta: ventana transparente (desenfocada por Better Blur DX),
# esquinas redondeadas como el resto de ventanas y barra de desplazamiento con el mismo tinte.
# Uso: tema/apps/tatakai/aplicar-tatakai.sh [ruta/al/Tatakai.AppImage]
# Se puede volver a ejecutar sin problema (p. ej. tras cada actualización de Tatakai, que deshace el parche).
set -euo pipefail
cd "$(dirname "$0")"
APP="${1:-$HOME/Aplicaciones/Tatakai/Tatakai.AppImage}"
CFG="$HOME/.config/Tatakai"

# 1. Modo de ventana transparente (propio de Tatakai; lo lee al arrancar)
mkdir -p "$CFG"
cp -f backdrop.json "$CFG/backdrop.json"

# 2. Esquinas redondeadas también para Tatakai (no lleva decoración de KWin)
INC=$(kreadconfig6 --file kwinrc --group Round-Corners --key Inclusions)
case ",$INC," in *,tatakai,*) ;; *) kwriteconfig6 --file kwinrc --group Round-Corners --key Inclusions "${INC:+$INC,}tatakai";; esac
qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.reconfigureEffect kwin4_effect_shapecorners >/dev/null 2>&1 || true

# 3. Parche de la barra de desplazamiento dentro del AppImage
if [ ! -f "$APP" ]; then
  echo "No encuentro $APP: me salto el parche de la barra (pasa la ruta como argumento)."
else
  for t in unsquashfs mksquashfs; do
    command -v "$t" >/dev/null || { echo "Falta $t: sudo pacman -S squashfs-tools"; exit 1; }
  done
  OP=$(python3 -I -c 'import json,sys;v=float(json.load(open(sys.argv[1])).get("opacity",.82));print(("%.2f"%v).lstrip("0") if v<1 else "1")' "$CFG/backdrop.json")
  W="${XDG_CACHE_HOME:-$HOME/.cache}/tatakai-parche"
  rm -rf "$W"; mkdir -p "$W"
  OFF=$("$APP" --appimage-offset)
  echo "Extrayendo Tatakai..."
  unsquashfs -q -n -d "$W/root" -o "$OFF" "$APP"
  python3 -I parche-barra.py "$W/root/resources/app.asar" "$OP"
  echo "Reempaquetando..."
  head -c "$OFF" "$APP" > "$W/runtime"
  mksquashfs "$W/root" "$W/fs.sqfs" -comp gzip -b 131072 -all-root -noappend -no-progress -quiet
  cat "$W/runtime" "$W/fs.sqfs" > "$W/Tatakai.AppImage"; chmod 755 "$W/Tatakai.AppImage"
  [ -e "$APP.original" ] || cp --reflink=auto -p "$APP" "$APP.original"
  mv -f "$W/Tatakai.AppImage" "$APP"
  rm -rf "$W"
fi

echo "Tatakai listo. Reinícialo para ver los cambios."
echo "Falta crear el tema de colores dentro de la app: mira tema/apps/tatakai/README.md."

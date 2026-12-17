#!/usr/bin/env bash
# Arranque de Tinta (Plymouth): la gota de tinta que abre el anillo del reloj. Necesita sudo: instala el tema en
# /usr/share/plymouth/themes/tinta, lo pone por defecto y regenera el initramfs (lo mismo que en cada actualización
# del kernel). Antes guarda una copia de las imágenes de /boot en /boot/respaldo-tinta/.
# Volver al de antes: sudo plymouth-set-default-theme -R <tema>   (el anterior se guarda en /boot/respaldo-tinta/tema)
set -eu
cd "$(dirname "$0")"
command -v plymouth-set-default-theme >/dev/null || { echo "AVISO: Plymouth no está instalado; se omite el arranque"; exit 0; }
TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT
python3 -I construir-arranque.py "$TMP"
cp tinta.plymouth tinta.script "$TMP/"
sudo install -d -m755 /usr/share/plymouth/themes/tinta
sudo install -m644 "$TMP"/* /usr/share/plymouth/themes/tinta/
ANTES=$(plymouth-set-default-theme)
if [ "$ANTES" != tinta ]; then
  sudo install -d -m755 /boot/respaldo-tinta
  sudo cp -a /boot/initramfs-*.img /boot/respaldo-tinta/ 2>/dev/null || true
  echo "$ANTES" | sudo tee /boot/respaldo-tinta/tema >/dev/null
fi
sudo plymouth-set-default-theme -R tinta
echo "Arranque de Tinta instalado (se ve en el próximo arranque; antes: «$ANTES»)."

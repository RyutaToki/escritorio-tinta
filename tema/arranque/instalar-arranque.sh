#!/usr/bin/env bash
# Arranque de Tinta (Plymouth): la gota de tinta que abre el anillo del reloj. Necesita sudo: instala el tema en
# /usr/share/plymouth/themes/tinta, lo pone por defecto y regenera el initramfs (lo mismo que en cada actualización
# del kernel). Antes guarda una copia de las imágenes de /boot en /var/lib/tinta/respaldo-arranque/ (no en /boot, que
# en algunos equipos es una partición EFI pequeña), con el nombre del tema anterior en «tema».
# Volver al de antes: sudo plymouth-set-default-theme -R "$(cat /var/lib/tinta/respaldo-arranque/tema)"
set -eu
cd "$(dirname "$0")"
command -v plymouth-set-default-theme >/dev/null || { echo "AVISO: Plymouth no está instalado; se omite el arranque"; exit 0; }
TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT
python3 -I construir-arranque.py "$TMP"
cp tinta.plymouth tinta.script "$TMP/"

# Sin consola entre la gota y el escritorio: Plymouth se cierra antes de que arranque el inicio de sesión, y sin esto se
# ve la consola de texto un momento. Con --retain-splash la última imagen (el anillo) se queda hasta que entra Plasma.
QUIT=/etc/systemd/system/plymouth-quit.service.d/tinta.conf
printf '[Service]\nExecStart=\nExecStart=-/usr/bin/plymouth quit --retain-splash\n' > "$TMP/quit.conf"
if ! cmp -s "$TMP/quit.conf" "$QUIT" 2>/dev/null; then
  sudo install -D -m644 "$TMP/quit.conf" "$QUIT" && sudo systemctl daemon-reload
fi
rm "$TMP/quit.conf"
# Y que el kernel y systemd no escriban mensajes encima («quiet»), si se arranca con GRUB
if [ -f /etc/default/grub ] && command -v grub-mkconfig >/dev/null &&
   ! grep -Eq "^GRUB_CMDLINE_LINUX_DEFAULT=.*\bquiet\b" /etc/default/grub; then
  sudo cp -n /etc/default/grub /etc/default/grub.antes-tinta
  sudo sed -i -E "s/^(GRUB_CMDLINE_LINUX_DEFAULT=['\"])/\1quiet /" /etc/default/grub
  sudo grub-mkconfig -o /boot/grub/grub.cfg
fi

if [ "$(plymouth-set-default-theme)" = tinta ] && diff -rq "$TMP" /usr/share/plymouth/themes/tinta >/dev/null 2>&1; then
  echo "Arranque de Tinta ya instalado y sin cambios."; exit 0
fi
sudo install -d -m755 /usr/share/plymouth/themes/tinta
sudo install -m644 "$TMP"/* /usr/share/plymouth/themes/tinta/
ANTES=$(plymouth-set-default-theme)
RESPALDO=/var/lib/tinta/respaldo-arranque
if [ "$ANTES" != tinta ]; then
  sudo install -d -m700 "$RESPALDO"
  shopt -s nullglob; IMAGENES=(/boot/initramfs-*.img); shopt -u nullglob
  if [ ${#IMAGENES[@]} -gt 0 ]; then sudo cp -a "${IMAGENES[@]}" "$RESPALDO/"
  else echo "AVISO: no hay /boot/initramfs-*.img que guardar (¿imágenes unificadas?); sigo sin copia"; fi
  echo "$ANTES" | sudo tee "$RESPALDO/tema" >/dev/null
fi
grep -Eq '^HOOKS=.*\bplymouth\b' /etc/mkinitcpio.conf 2>/dev/null ||
  echo "AVISO: «plymouth» no está en HOOKS de /etc/mkinitcpio.conf: el tema queda puesto pero no se verá"
# Sin -R: plymouth-set-default-theme da éxito aunque falle mkinitcpio, así que se regenera aparte para enterarse
sudo plymouth-set-default-theme tinta
if ! sudo mkinitcpio -P; then
  echo "ERROR: no se pudo regenerar el initramfs. Revisa la salida de mkinitcpio; el equipo sigue arrancando con las"
  echo "  imágenes que haya en /boot (copia de las anteriores en $RESPALDO)."
  exit 1
fi
echo "Arranque de Tinta instalado (se ve en el próximo arranque; antes: «$ANTES»)."

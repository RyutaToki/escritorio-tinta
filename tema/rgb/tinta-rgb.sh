#!/usr/bin/env bash
# RGB de Tinta: ratón y teclado en el naranja del escritorio (#e2582c); placa y gráfica apagadas.
# Va por nombre de dispositivo (no por perfil de OpenRGB, que depende de números de serie y rutas),
# así funciona igual en el PC y en el portátil; lo que no esté conectado se salta.
COLOR="${1:-E2582C}"
lista=$(openrgb --noautoconnect --list-devices 2>/dev/null | sed -nE 's/^([0-9]+): (.*)$/\1|\2/p')
args=()
while IFS='|' read -r i nombre; do
  [ -n "$i" ] || continue
  case "$nombre" in
    G502*|G515*|*Mouse*|*Keyboard*|*Teclado*|*Rat[oó]n*) args+=(-d "$i" -m static -c "$COLOR") ;;
    *Radeon*|*GeForce*|*Nitro*)                          args+=(-d "$i" -m off) ;;
    MSI*|ASUS*|*B650*|*X670*)                            args+=(-d "$i" -m direct -c 000000) ;;
  esac
done <<< "$lista"
[ ${#args[@]} -gt 0 ] || { echo "Sin dispositivos RGB reconocidos"; exit 0; }
openrgb --noautoconnect "${args[@]}"

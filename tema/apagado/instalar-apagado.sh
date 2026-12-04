#!/usr/bin/env bash
# Instala el apagado de Tinta: cierre de programas (Steam bloqueaba el apagado) y la despedida en polvo.
# Uso: tema/apagado/instalar-apagado.sh   (lo llama aplicar-tinta.sh)
set -e
aqui="$(cd "$(dirname "$0")" && pwd)"
raiz="$(cd "$aqui/../.." && pwd)"

mkdir -p ~/.local/bin ~/.config/systemd/user ~/.local/share/escritorio-tinta
install -m755 "$aqui/cierre-al-apagar" "$aqui/tinta-despedida" "$aqui/tinta-cursor-polvo" ~/.local/bin/
install -m644 "$aqui/cierre-al-apagar.service" "$aqui/tinta-despedida.service" ~/.config/systemd/user/
# El cursor de la despedida se deshace con el mismo shader que los widgets
install -m644 "$raiz/plasmoides/_comun/polvo.frag.qsb" ~/.local/share/escritorio-tinta/

systemctl --user daemon-reload
systemctl --user enable --now cierre-al-apagar.service tinta-despedida.service 2>/dev/null || true

# logind solo deja 5 s de margen al bloqueo "delay"; la despedida necesita hasta 15 s.
if ! cmp -s "$aqui/logind-tinta-despedida.conf" /etc/systemd/logind.conf.d/tinta-despedida.conf 2>/dev/null; then
  if sudo -n true 2>/dev/null; then
    sudo install -Dm644 "$aqui/logind-tinta-despedida.conf" /etc/systemd/logind.conf.d/tinta-despedida.conf
  else
    echo "Falta (con sudo): install -Dm644 $aqui/logind-tinta-despedida.conf /etc/systemd/logind.conf.d/tinta-despedida.conf"
  fi
fi

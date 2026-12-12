#!/usr/bin/env bash
# Instala Crono Elden en ~/.local/share/crono-elden (no pisa splits.json ni config.json si ya existen).
set -eu
cd "$(dirname "$0")"
D="$HOME/.local/share/crono-elden"; mkdir -p "$D/igt" ~/.local/bin ~/.local/share/applications
cp -f crono.py "$D/"; cp -f igt/crono-igt.c "$D/igt/"
for f in splits.json config.json; do [ -f "$D/$f" ] || cp "$f" "$D/"; done
gcc -O2 -o "$D/igt/crono-igt" "$D/igt/crono-igt.c"
# Leer la memoria del juego con ptrace_scope=1 necesita esta capacidad (recompilar la borra)
sudo setcap cap_sys_ptrace=ep "$D/igt/crono-igt"
install -m755 crono-elden ~/.local/bin/crono-elden
cp -f crono-elden.desktop ~/.local/share/applications/
# Las teclas F del mando salen por el dispositivo virtual «padctl-aux» (root:input): acceso para la sesión
if [ ! -f /etc/udev/rules.d/71-padctl-aux.rules ]; then
  echo 'SUBSYSTEM=="input", KERNEL=="event*", ATTRS{name}=="padctl-aux", TAG+="uaccess"' | sudo tee /etc/udev/rules.d/71-padctl-aux.rules >/dev/null
  sudo udevadm control --reload
fi
echo "Crono Elden instalado."

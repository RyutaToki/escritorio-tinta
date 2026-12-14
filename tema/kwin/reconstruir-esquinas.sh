#!/usr/bin/env bash
# Recompila el efecto Rounded Corners contra el KWin instalado.
# El paquete de los repos a veces va por detrás de KWin y entonces no carga:
#   journalctl --user -b | grep shapecorners  ->  "was built for a different version of KWin"
# Instala kwin-effect-rounded-corners-git (AUR) en su lugar. Pide la contraseña de sudo al instalar.
set -euo pipefail
W="${XDG_CACHE_HOME:-$HOME/.cache}/tinta-esquinas"
rm -rf "$W"; mkdir -p "$W"; cd "$W"
git clone -q https://aur.archlinux.org/kwin-effect-rounded-corners-git.git
cd kwin-effect-rounded-corners-git
makepkg -s -f --noconfirm
if pacman -Q kwin-effect-rounded-corners >/dev/null 2>&1; then
  sudo pacman -Rdd --noconfirm kwin-effect-rounded-corners
fi
sudo pacman -U --noconfirm ./kwin-effect-rounded-corners-git-*.pkg.tar.zst
qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.unloadEffect kwin4_effect_shapecorners >/dev/null 2>&1 || true
qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.loadEffect kwin4_effect_shapecorners >/dev/null
echo "Rounded Corners cargado: $(qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.isEffectLoaded kwin4_effect_shapecorners)"
rm -rf "$W"

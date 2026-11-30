#!/usr/bin/env bash
# Instala Millennium (temas para el cliente de Steam) desde el paquete millennium-bin del AUR,
# corrigiendo dos fallos de ese PKGBUILD para el cliente de 64 bits (steamrt64):
#  - no instalaba libmillennium_bootstrap_x64.so, libmillennium_x64.so ni libmillennium_luavm_x64
#    (vienen en el release oficial), y
#  - su .install solo enlazaba el bootstrap de 32 bits.
# Se usa el .install del paquete oficial `millennium` (SteamClientHomebrew), que enlaza
# ubuntu12_64/libXtst.so.6 y steamrt64/libXtst.so.6. Pide la contraseña de sudo al instalar.
set -euo pipefail
W="${XDG_CACHE_HOME:-$HOME/.cache}/tinta-millennium"
rm -rf "$W"; mkdir -p "$W"; cd "$W"
git clone -q https://aur.archlinux.org/millennium-bin.git
git clone -q https://aur.archlinux.org/millennium.git
cp millennium/millennium.install millennium-bin/millennium-bin.install
cd millennium-bin
python3 -I - PKGBUILD <<'EOF'
import sys
p = sys.argv[1]; s = open(p).read()
ancla = '  install -m755 "${srcdir}/usr/lib/millennium/libmillennium_x86.so" "${pkgdir}/usr/lib/millennium/"\n'
extra = ''.join(f'  install -m755 "${{srcdir}}/usr/lib/millennium/{f}" "${{pkgdir}}/usr/lib/millennium/"\n'
                for f in ['libmillennium_bootstrap_x64.so', 'libmillennium_x64.so', 'libmillennium_luavm_x64'])
if 'libmillennium_x64.so' not in s:
    assert ancla in s, "El PKGBUILD de millennium-bin ha cambiado: revisa el parche"
    s = s.replace(ancla, ancla + extra)
open(p, 'w').write(s)
EOF
makepkg -f --noconfirm
sha256sum -c millennium-v*-linux-x86_64.sha256
pgrep -x steam >/dev/null && { steam -shutdown >/dev/null 2>&1 || true; for i in $(seq 1 40); do pgrep -x steam >/dev/null || break; sleep 1; done; }
sudo pacman -U --noconfirm ./millennium-bin-*.pkg.tar.zst
# Enlace de 32 bits que dejaba el .install antiguo (el cliente actual es de 64 bits)
[ -L "$HOME/.local/share/Steam/ubuntu12_32/libXtst.so.6" ] && sudo rm -f "$HOME/.local/share/Steam/ubuntu12_32/libXtst.so.6"
rm -rf "$W"
echo "Millennium instalado."

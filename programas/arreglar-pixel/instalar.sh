#!/usr/bin/env bash
# Instala arreglar-pixel (parpadeo rápido sobre un píxel atascado). Uso: arreglar-pixel [PANTALLA, p. ej. DP-2]
set -eu
cd "$(dirname "$0")"
mkdir -p ~/.local/share/arreglar-pixel ~/.local/bin
cp -f pixel.py ~/.local/share/arreglar-pixel/
install -m755 arreglar-pixel ~/.local/bin/arreglar-pixel
echo "arreglar-pixel instalado."

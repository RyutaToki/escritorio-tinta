#!/usr/bin/env bash
# Instala los programas propios que acompañan a Tinta.
cd "$(dirname "$0")"
for p in crono-elden arreglar-pixel cambiar-audio; do "./$p/instalar.sh"; done

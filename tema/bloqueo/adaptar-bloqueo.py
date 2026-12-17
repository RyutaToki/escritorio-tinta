#!/usr/bin/env python3
"""Cambia el reloj del bloqueo de Plasma (LockScreenUi.qml) por el anillo de Tinta. Sale con 1 si no reconoce el archivo.
El bloque «Clock { id: clock … }» pasa a «AnilloBloqueo { id: clock … }» a pantalla completa, y la sombra que Plasma
le ponía (DropShadow «clockShadow», que haría una sombra de toda la pantalla) se apaga: el anillo lleva la suya."""
import re, sys
from pathlib import Path

ANILLO = """        AnilloBloqueo {
            id: clock
            anchors.fill: parent
            enUso: lockScreenRoot.uiVisible
            visible: config.alwaysShowClock
        }
"""


def adaptar(texto):
    # El bloque del reloj: desde «Clock {» (con «id: clock» dentro) hasta su llave de cierre a la misma sangría
    m = re.search(r"^( *)Clock \{\n(?:(?!^\1\}).*\n)*?^\1\}\n", texto, re.M)
    if not m or "id: clock" not in m.group(0):
        return None
    texto = texto[:m.start()] + ANILLO + texto[m.end():]
    # La sombra de Plasma para el reloj
    s = re.search(r"^( *)DropShadow \{\n(?:(?!^\1\}).*\n)*?^\1\}\n", texto, re.M)
    if not s or "id: clockShadow" not in s.group(0):
        return None
    bloque = re.sub(r"^(\s*)visible:.*$", r"\1visible: false", s.group(0), count=1, flags=re.M)
    if "visible: false" not in bloque:
        bloque = bloque.replace("id: clockShadow\n", "id: clockShadow\n" + s.group(1) + "    visible: false\n", 1)
    return texto[:s.start()] + bloque + texto[s.end():]


def main(ruta):
    p = Path(ruta)
    nuevo = adaptar(p.read_text())
    if nuevo is None:
        return 1
    p.write_text(nuevo)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1]))

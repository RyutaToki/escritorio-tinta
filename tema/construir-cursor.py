#!/usr/bin/env python3
"""Cursor «Tinta»: cristal gris con borde blanco, todo redondeado, sombra suave y los detalles en naranja.
   python3 construir-cursor.py      → tema/cursor/Tinta (lo copia aplicar-tinta.sh a ~/.local/share/icons)
Necesita rsvg-convert y xcursorgen. Lo que no tiene forma propia se hereda de Breeze."""
import os, shutil, subprocess, tempfile
from pathlib import Path

TINTA, CREMA, ACENTO = "#5f5b65", "#ffffff", "#e2582c"
VIDRIO = 'fill-opacity="0.94"'
TAMANOS = (24, 32, 48, 64, 96)
SALIDA = Path(__file__).resolve().parent / "cursor" / "Tinta-cursor"

SOMBRA = ('<defs><filter id="s" x="-30%" y="-30%" width="160%" height="160%">'
          '<feGaussianBlur in="SourceAlpha" stdDeviation="0.9"/><feOffset dy="0.8"/>'
          '<feComponentTransfer><feFuncA type="linear" slope="0.45"/></feComponentTransfer>'
          '<feMerge><feMergeNode/><feMergeNode in="SourceGraphic"/></feMerge></filter></defs>')
FLECHA = ("M4.6 3.9 Q4 3.4 4 4.3 L4 22.2 Q4 23.6 5.1 22.7 L9.3 19.2 L12.4 26.3 Q12.9 27.2 13.8 26.8 L15.6 26 Q16.5 25.6 16.1 24.7 L13.1 17.9 L18.6 17.6 Q19.9 17.5 18.9 16.6 Z")
FILO = f'stroke="{CREMA}" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"'


def flecha(relleno=TINTA):
    return f'<path d="{FLECHA}" fill="{relleno}" {VIDRIO if relleno == TINTA else ""} {FILO}/>'


def insignia(simbolo):
    """Flecha con una burbuja redonda de tinta en la esquina: el símbolo naranja dice la función."""
    return (flecha() + f'<circle cx="23.5" cy="23.5" r="6.6" fill="{TINTA}" {VIDRIO} stroke="{CREMA}" stroke-width="1.5"/>' + simbolo)


def raya(d, ancho=1.6, color=ACENTO):
    return f'<path d="{d}" fill="none" stroke="{color}" stroke-width="{ancho}" stroke-linecap="round" stroke-linejoin="round"/>'


def doble(d):
    """Flecha doble de redimensionar: cuerpo de tinta con filo crema (centrada en 16,16)."""
    return f'<path d="{d}" fill="{TINTA}" {VIDRIO} {FILO}/>'


NS = "M16 3.8 L21.2 9.4 Q21.6 10 20.8 10 H18 V22 H20.8 Q21.6 22 21.2 22.6 L16 28.2 L10.8 22.6 Q10.4 22 11.2 22 H14 V10 H11.2 Q10.4 10 10.8 9.4 Z"
def girada(grados): return f'<g transform="rotate({grados} 16 16)">{doble(NS)}</g>'


def anillo(paso, total, cx=23.5, cy=23.5, r=4.2):
    long = 2 * 3.14159 * r
    return (f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="none" stroke="#ffffff" stroke-opacity="0.18" stroke-width="2"/>'
            f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="none" stroke="{ACENTO}" stroke-width="2" stroke-linecap="round" '
            f'stroke-dasharray="{long * 0.3:.2f} {long:.2f}" transform="rotate({360 * paso / total - 90} {cx} {cy})"/>')


PUNTA, CENTRO = (4, 3), (16, 16)
# nombre: (contenido, punto activo, alias)
CURSORES = {
    "default": (flecha(), PUNTA, "left_ptr arrow top_left_arrow right_ptr center_ptr dnd-none"),
    "pointer": (flecha(ACENTO), PUNTA, "hand1 hand2 pointing_hand"),
    "text": (raya("M12.5 6 Q16 6 16 9 Q16 6 19.5 6 M16 9 V23 M12.5 26 Q16 26 16 23 Q16 26 19.5 26", 4.2, TINTA)
             + raya("M12.5 6 Q16 6 16 9 Q16 6 19.5 6 M16 9 V23 M12.5 26 Q16 26 16 23 Q16 26 19.5 26", 1.7, CREMA),
             CENTRO, "ibeam xterm"),
    "crosshair": (raya("M16 4 V12 M16 20 V28 M4 16 H12 M20 16 H28", 4.2, TINTA) + raya("M16 4 V12 M16 20 V28 M4 16 H12 M20 16 H28", 1.6, CREMA)
                  + f'<circle cx="16" cy="16" r="1.8" fill="{ACENTO}"/>', CENTRO, "cross tcross plus cell color-picker pencil draft"),
    "not-allowed": (insignia(raya("M20.6 26.4 L26.4 20.6", 1.8)), PUNTA,
                    "forbidden crossed_circle no-drop dnd-no-drop circle pirate x-cursor wayland-cursor"),
    "help": (insignia(raya("M21.6 21.8 Q21.6 19.8 23.5 19.8 Q25.4 19.8 25.4 21.6 Q25.4 23 23.5 23.6 V24.6", 1.5)
                      + f'<circle cx="23.5" cy="26.9" r="0.95" fill="{ACENTO}"/>'), PUNTA, "question_arrow left_ptr_help whats_this"),
    "copy": (insignia(raya("M23.5 20.3 V26.7 M20.3 23.5 H26.7", 1.8)), PUNTA, "dnd-copy"),
    "alias": (insignia(raya("M21 26 L26 21 M22.6 21 H26 V24.4", 1.5)), PUNTA, "link"),
    "context-menu": (insignia(raya("M20.8 21.3 H26.2 M20.8 23.5 H26.2 M20.8 25.7 H26.2", 1.2)), PUNTA, ""),
    "grab": (insignia(raya("M21.3 26 V21.4 M23.5 26 V20.4 M25.7 26 V21.4", 1.4)), PUNTA, "openhand"),
    "grabbing": (insignia(raya("M21.3 25.8 V23 M23.5 25.8 V22.6 M25.7 25.8 V23 M20.8 25.8 H26.2", 1.4)), PUNTA, "closedhand dnd-move"),
    "move": (doble(NS) + girada(90) + f'<circle cx="16" cy="16" r="2" fill="{ACENTO}"/>', CENTRO, "all-scroll fleur size_all"),
    "ns-resize": (doble(NS), CENTRO, "n-resize s-resize size-ver size_ver v_double_arrow sb_v_double_arrow top_side bottom_side up-arrow down-arrow row-resize split_v"),
    "ew-resize": (girada(90), CENTRO, "e-resize w-resize size-hor size_hor h_double_arrow sb_h_double_arrow left_side right_side left-arrow right-arrow col-resize split_h"),
    "nwse-resize": (girada(-45), CENTRO, "nw-resize se-resize size-fdiag size_fdiag top_left_corner bottom_right_corner"),
    "nesw-resize": (girada(45), CENTRO, "ne-resize sw-resize size-bdiag size_bdiag top_right_corner bottom_left_corner"),
    "zoom-in": (insignia(raya("M23.5 21.2 V25.8 M21.2 23.5 H25.8", 1.5)), PUNTA, ""),
    "zoom-out": (insignia(raya("M21.2 23.5 H25.8", 1.5)), PUNTA, ""),
}
ANIMADOS = {
    "wait": (lambda p, t: f'<circle cx="16" cy="16" r="9" fill="{TINTA}" {VIDRIO} stroke="{CREMA}" stroke-width="1.8"/>'
             + anillo(p, t, 16, 16, 5.2), CENTRO, "watch"),
    "progress": (lambda p, t: insignia(anillo(p, t)), PUNTA, "half-busy left_ptr_watch"),
}


def svg(contenido):
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 32 32">{SOMBRA}<g filter="url(#s)">{contenido}</g></svg>'


def compilar(nombre, cuadros, punto, retardo, tmp):
    lineas = []
    for i, contenido in enumerate(cuadros):
        origen = tmp / f"{nombre}-{i}.svg"; origen.write_text(svg(contenido))
        for tam in TAMANOS:
            png = tmp / f"{nombre}-{i}-{tam}.png"
            subprocess.run(["rsvg-convert", "-w", str(tam), "-h", str(tam), "-o", png, origen], check=True)
            k = tam / 32
            lineas.append(f"{tam} {round(punto[0] * k)} {round(punto[1] * k)} {png}" + (f" {retardo}" if len(cuadros) > 1 else ""))
    conf = tmp / f"{nombre}.conf"; conf.write_text("\n".join(lineas) + "\n")
    subprocess.run(["xcursorgen", conf, SALIDA / "cursors" / nombre], check=True)


def enlazar(destino, nombres):
    for n in nombres.split():
        e = SALIDA / "cursors" / n
        if not e.exists() and not e.is_symlink(): e.symlink_to(destino)


def alias_de_breeze():
    breeze = Path("/usr/share/icons/breeze_cursors/cursors")
    grupos = {}
    for f in breeze.iterdir(): grupos.setdefault(os.path.realpath(f), []).append(f.name)
    for nombres in grupos.values():
        conocido = next((n for n in nombres if (SALIDA / "cursors" / n).exists()), None)
        if conocido: enlazar(os.path.basename(os.path.realpath(SALIDA / "cursors" / conocido)), " ".join(nombres))


if __name__ == "__main__":
    shutil.rmtree(SALIDA, ignore_errors=True); (SALIDA / "cursors").mkdir(parents=True)
    (SALIDA / "index.theme").write_text("[Icon Theme]\nName=Tinta (cursor)\nComment=Cursor del escritorio Tinta\nInherits=breeze_cursors\n")
    with tempfile.TemporaryDirectory() as t:
        tmp = Path(t)
        for nombre, (contenido, punto, alias) in CURSORES.items():
            compilar(nombre, [contenido], punto, 0, tmp); enlazar(nombre, alias)
        for nombre, (dibujo, punto, alias) in ANIMADOS.items():
            compilar(nombre, [dibujo(p, 16) for p in range(16)], punto, 55, tmp); enlazar(nombre, alias)
    alias_de_breeze()
    print("Cursor Tinta en", SALIDA)

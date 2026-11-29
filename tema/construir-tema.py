# Construye los SVG del tema de Plasma «Tinta» en plasma-tinta/ (variantes normal, translucent y solid).
#   python3 construir-tema.py
# Las piezas mask-* marcan dónde desenfoca KWin: mismas medidas que el cristal y sin hint-*-margin
# (sin ellas KWin desenfoca el rectángulo entero y asoman cuadrados en las esquinas). Tras cambiarlas hay que
# borrar ~/.cache/ksvg-elements, o Plasma sigue usando la geometría vieja.
# Todo es cristal limpio: sin trazos, esquinas redondeadas y piezas ESTIRADAS (hint-stretch-borders).
# Si se repitieran baldosas semitransparentes, cada junta se vería como una raya.
import os
BASE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "plasma-tinta")
TINTA = "#0e0d10"
# Mismo cristal que las tarjetas del escritorio (Cristal.qml): tinte 0.42. El filo (FILO) no se usa en las piezas:
# con trazos, Plasma calcula mal el tamaño de cada pieza y salen costuras y cuadrados en las esquinas.
CRISTAL = 0.42
FILO = 'stroke="#ffffff" stroke-opacity="0.16" stroke-width="1"'

def marco(out, pref, ox, oy, R, margen, relleno, visible=True, trazo=None):
    """Las 9 piezas de un FrameSvg con prefijo `pref` y esquinas de radio R, en (ox, oy).
    `trazo` (atributos de stroke) dibuja el filo de 1 px por dentro del borde, como el de las tarjetas del escritorio."""
    def caja(i, x, y, w, h, dentro=""):
        out.append(f'<g id="{pref}{i}"><rect x="{x}" y="{y}" width="{w}" height="{h}" fill="#000" fill-opacity="0"/>{dentro if visible else ""}</g>')
    X0, X1, X2 = ox, ox + R, ox + 2 * R; Y0, Y1, Y2 = oy, oy + R, oy + 2 * R
    r, h = R - 0.5, 0.5   # radio y desplazamiento del filo
    def filo(d): return f'<path d="{d}" fill="none" {trazo}/>' if trazo else ""
    caja("topleft", X0, Y0, R, R, f'<path d="M{X0},{Y1} A{R},{R} 0 0 1 {X1},{Y0} L{X1},{Y1} Z" {relleno}/>'
         + filo(f"M{X0+h},{Y1} A{r},{r} 0 0 1 {X1},{Y0+h}"))
    caja("topright", X2, Y0, R, R, f'<path d="M{X2},{Y0} A{R},{R} 0 0 1 {X2+R},{Y1} L{X2},{Y1} Z" {relleno}/>'
         + filo(f"M{X2},{Y0+h} A{r},{r} 0 0 1 {X2+R-h},{Y1}"))
    caja("bottomleft", X0, Y2, R, R, f'<path d="M{X0},{Y2} A{R},{R} 0 0 0 {X1},{Y2+R} L{X1},{Y2} Z" {relleno}/>'
         + filo(f"M{X0+h},{Y2} A{r},{r} 0 0 0 {X1},{Y2+R-h}"))
    caja("bottomright", X2, Y2, R, R, f'<path d="M{X2},{Y2+R} A{R},{R} 0 0 0 {X2+R},{Y2} L{X2},{Y2} Z" {relleno}/>'
         + filo(f"M{X2},{Y2+R-h} A{r},{r} 0 0 0 {X2+R-h},{Y2}"))
    filos = {"top": f"M{X1},{Y0+h} H{X2}", "bottom": f"M{X1},{Y2+R-h} H{X2}",
             "left": f"M{X0+h},{Y1} V{Y2}", "right": f"M{X2+R-h},{Y1} V{Y2}", "center": ""}
    for nom, x, y in [("top", X1, Y0), ("bottom", X1, Y2), ("left", X0, Y1), ("right", X2, Y1), ("center", X1, Y1)]:
        caja(nom, x, y, R, R, f'<rect x="{x}" y="{y}" width="{R}" height="{R}" {relleno}/>' + (filo(filos[nom]) if filos[nom] else ""))
    if margen is not None and not pref.startswith("mask-"):   # la máscara nunca lleva márgenes (con ellos se descoloca)
        m = max(margen, 1)
        caja("hint-top-margin", ox + 3 * R + 8, oy, 1, m); caja("hint-bottom-margin", ox + 3 * R + 10, oy, 1, m)
        caja("hint-left-margin", ox + 3 * R + 12, oy, m, 1); caja("hint-right-margin", ox + 3 * R + 12, oy + 4, m, 1)
    return 3 * R + 40

def svg(out, ancho, alto):
    out.append('<g id="hint-stretch-borders"><rect x="0" y="0" width="1" height="1" fill="#000" fill-opacity="0"/></g>')
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{ancho}" height="{alto}">' + "".join(out) + "</svg>"

def tinta(op): return f'fill="{TINTA}" fill-opacity="{op}"'
NEGRO = 'fill="#000"'

def panel(op):
    """Dock (y cualquier panel); el panel de arriba (north) es invisible para que solo se vea la isla."""
    out, R = [], 16   # el dock mide 62 px: dos esquinas de más de ~20 no caben y Plasma las descoloca
    for n, (pref, vis) in enumerate([("", True), ("south-", True), ("east-", True), ("west-", True), ("north-", False)]):
        marco(out, pref, 0, n * 100, R, 9 if vis else 0, tinta(op), vis)
        marco(out, "mask-" + pref, 120, n * 100, R, None, NEGRO, vis)
        if not vis:   # máscara vacía = KWin desenfoca/contrasta toda la ventana (el rectángulo gris tras la isla): 1 px basta
            i = next(k for k, g in enumerate(out) if g.startswith(f'<g id="mask-{pref}topleft">'))
            out[i] = out[i].replace("</g>", f'<rect x="120" y="{n * 100}" width="1" height="1" fill="#000"/></g>')
    return svg(out, 240, 500)

def dialogo(op, R=18, margen=None):
    """Desplegables de Plasma (lanzador, bandeja, calendario) y tooltips."""
    out = []
    marco(out, "", 0, 0, R, margen, tinta(op), True); marco(out, "mask-", 0, 100, R, None, NEGRO)
    return svg(out, 200, 200)

def tareas():
    """Resaltados del dock: discretos y redondeados. Normal y minimizada sin fondo."""
    out, R = [], 12
    for n, (pref, relleno, vis) in enumerate([
        ("normal-", NEGRO, False), ("minimized-", NEGRO, False),
        ("hover-", 'fill="#ffffff" fill-opacity="0.05"', True),
        ("focus-", 'fill="#ffffff" fill-opacity="0.07"', True),
        ("attention-", 'fill="#e2582c" fill-opacity="0.45"', True)]):
        marco(out, pref, 0, n * 60, R, 2, relleno, vis)
    return svg(out, 100, 300)

def pestanas():
    """Indicador de applet desplegado. Arriba (la isla) nada; en el dock, el mismo resalte suave que las tareas."""
    out, R = [], 12
    for n, pref in enumerate(["north-", "south-", "east-", "west-"]):
        marco(out, pref + "active-tab-", 0, n * 60, R, 2, 'fill="#ffffff" fill-opacity="0.14"', pref != "north-")
    return svg(out, 100, 240)

for variante, op_panel, op_dlg in [("", 0.30, CRISTAL), ("translucent/", 0.30, CRISTAL), ("solid/", 0.80, 0.94)]:
    archivos = {"widgets/panel-background.svg": panel(op_panel), "dialogs/background.svg": dialogo(op_dlg),
                "widgets/tooltip.svg": dialogo(min(op_dlg + 0.2, 0.94), R=12, margen=8), "widgets/tasks.svg": tareas(), "widgets/tabbar.svg": pestanas()}
    for ruta, contenido in archivos.items():
        p = os.path.join(BASE, variante, ruta); os.makedirs(os.path.dirname(p), exist_ok=True)
        open(p, "w").write(contenido)
print("Tema Tinta construido en", BASE)

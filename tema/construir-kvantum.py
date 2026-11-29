# Construye el tema Kvantum «TintaGlass» (menús, tooltips y widgets de las apps Qt) en TintaGlass/.
#   python3 construir-kvantum.py
# Parte de KvDark completo y lo cambia por encima: colores de Tinta, más menús y tooltips de cristal
# redondeado dibujados aquí. KvDark no dibuja marco de menú: pinta un rectángulo plano y opaco.
import os, re, configparser
SRC = "/usr/share/Kvantum/KvDark"
DST = os.path.join(os.path.dirname(os.path.abspath(__file__)), "TintaGlass")
os.makedirs(DST, exist_ok=True)

GENERAL = {
    # En Wayland Kvantum no puede pedir desenfoque a KWin: lo pone Better Blur DX («blur forzado» a todas las ventanas).
    # Ventanas translúcidas como la consola (Dolphin con la vista transparente) y menús de cristal.
    "composite": "true", "translucent_windows": "true", "transparent_dolphin_view": "true", "blurring": "false", "popup_blurring": "false",
    "popup_blurring_radius": "14", "menu_blur_radius": "14", "tooltip_blur_radius": "12",
    "reduce_menu_opacity": "0", "reduce_window_opacity": "34", "menu_shadow_depth": "0", "tooltip_shadow_depth": "0",
    "spread_menuitems": "true", "menu_separator_height": "9", "submenu_overlap": "0", "submenu_delay": "180",
    "left_tabs": "true", "attach_active_tab": "true", "group_toolbar_buttons": "true",
    "spread_progressbar": "true", "progressbar_thickness": "6", "scroll_arrows": "false",
    "comment": "Cristal tinta para el escritorio Liquid Glass", "author": "Tinta (basado en KvDark de Tsu Jan)",
}
COLORES = {
    "window.color": "#141216", "base.color": "#18161b00", "alt.base.color": "#ffffff08", "button.color": "#221f25",
    "light.color": "#2c2830", "mid.light.color": "#27232a", "dark.color": "#0e0d10", "mid.color": "#1b181d",
    "highlight.color": "#e2582c", "inactive.highlight.color": "#9c4426", "text.color": "#f3efe9",
    "window.text.color": "#f3efe9", "button.text.color": "#f3efe9", "disabled.text.color": "#6f6861",
    "tooltip.text.color": "#f3efe9", "highlight.text.color": "#ffffff", "link.color": "#f08a5d",
    "link.visited.color": "#c9785a", "progress.indicator.text.color": "#ffffff",
}
SECCIONES = {
    "Menu": {"inherits": "PanelButtonCommand", "frame": "true", "frame.element": "tinta-menu", "interior": "true",
             "interior.element": "tinta-menu", "frame.top": "12", "frame.bottom": "12", "frame.left": "12", "frame.right": "12",
             "frame.expansion": "0", "text.margin.top": "0", "text.margin.bottom": "0", "text.margin.left": "0", "text.margin.right": "0",
             "text.shadow": "false"},
    "MenuItem": {"inherits": "PanelButtonCommand", "frame": "true", "frame.element": "tinta-item", "interior": "true",
                 "interior.element": "tinta-item", "frame.top": "7", "frame.bottom": "7", "frame.left": "7", "frame.right": "7",
                 "frame.expansion": "0", "text.margin.top": "3", "text.margin.bottom": "3", "text.margin.left": "6", "text.margin.right": "6",
                 "text.normal.color": "#f3efe9", "text.focus.color": "#ffffff", "text.press.color": "#ffffff", "text.toggle.color": "#ffffff",
                 "text.shadow": "false", "min_height": "+0.6font"},
    "ToolTip": {"frame": "true", "frame.element": "tinta-tip", "interior": "true", "interior.element": "tinta-tip",
                "frame.top": "9", "frame.bottom": "9", "frame.left": "9", "frame.right": "9", "frame.expansion": "0",
                "text.margin.top": "3", "text.margin.bottom": "3", "text.margin.left": "6", "text.margin.right": "6",
                "text.normal.color": "#f3efe9", "text.shadow": "false"},
}
# Controles planos de cristal como la consola: sin los degradados grises de KvDark y con la selección en naranja.
_m = lambda el, b: {"frame.element": el, "interior.element": el, "frame.top": str(b), "frame.bottom": str(b),
                    "frame.left": str(b), "frame.right": str(b), "frame.expansion": "0"}
SECCIONES.update({
    "Toolbar": {"inherits": "PanelButtonCommand", "frame": "false", "interior": "false", "frame.left": "0", "frame.right": "0",
                "frame.top": "2", "frame.bottom": "2", "indicator.size": "5"},
    "ToolbarButton": {"inherits": "PanelButtonCommand", **_m("tinta-tb", 8), "indicator.element": "arrow",
                      "text.normal.color": "#f3efe9", "text.focus.color": "#ffffff", "text.press.color": "#ffffff", "text.toggle.color": "#ffffff"},
    "ItemView": {"inherits": "PanelButtonCommand", **_m("tinta-vista", 8), "text.margin": "true", "frame.expansion": "12",
                 "text.normal.color": "#f3efe9", "text.focus.color": "#ffffff", "text.press.color": "#ffffff", "text.toggle.color": "#ffffff",
                 "text.margin.top": "0", "text.margin.bottom": "0", "text.margin.left": "2", "text.margin.right": "2", "min_height": "0"},
    "PanelButtonCommand": {"frame": "true", "interior": "true", **_m("tinta-boton", 9), "frame.expansion": "0",
                           "text.margin.top": "2", "text.margin.bottom": "2", "text.margin.left": "6", "text.margin.right": "6",
                           "indicator.element": "arrow", "indicator.size": "9",
                           "text.normal.color": "#f3efe9", "text.focus.color": "#ffffff", "text.press.color": "#ffffff",
                           "text.toggle.color": "#ffffff", "text.shadow": "false"},
    "Tab": {"inherits": "PanelButtonCommand", **_m("tinta-vista", 8), "frame.expansion": "16",
            "text.margin.left": "8", "text.margin.right": "8", "text.margin.top": "2", "text.margin.bottom": "2",
            "text.normal.color": "#b9b1a8", "text.focus.color": "#f3efe9", "text.press.color": "#ffffff", "text.toggle.color": "#ffffff"},
    "LineEdit": {"inherits": "PanelButtonCommand", **_m("tinta-campo", 9), "frame.expansion": "18",
                 "text.margin.left": "6", "text.margin.right": "6", "indicator.element": "carrow"},
})

# ---- kvconfig: KvDark + cambios ----
cfg = configparser.RawConfigParser(strict=False, interpolation=None); cfg.optionxform = str
cfg.read(os.path.join(SRC, "KvDark.kvconfig"), encoding="utf-8")
for sec, vals in [("%General", GENERAL), ("GeneralColors", COLORES), *SECCIONES.items()]:
    if sec in SECCIONES and cfg.has_section(sec): cfg.remove_section(sec)   # sustituir entera, sin restos de KvDark
    if not cfg.has_section(sec): cfg.add_section(sec)
    for k, v in vals.items(): cfg.set(sec, k, v)
with open(os.path.join(DST, "TintaGlass.kvconfig"), "w", encoding="utf-8") as f: cfg.write(f, space_around_delimiters=False)

# ---- SVG: KvDark + marcos de cristal ----
def marco(nombre, F, relleno, y, trazo=None):
    """Marco Kvantum `nombre` (interior + 8 piezas) con esquinas redondeadas de radio F.
    `trazo` dibuja el filo de 1 px por dentro del borde (el mismo que llevan las tarjetas del escritorio)."""
    x0, x1, x2 = 0, F, 2 * F; y0, y1, y2 = y, y + F, y + 2 * F
    q = F - 1  # radio interior del filo
    # El filo se dibuja RELLENO (tira de 1 px o anillo), nunca como stroke: Qt agranda la caja de un elemento con
    # stroke medio píxel por cada lado, y al estirar la pieza (p. ej. el borde superior a lo ancho de un botón)
    # quedaba un hueco de ~5 px junto a cada esquina por el que asomaba el fondo (los «recuadros negros»).
    if trazo:
        col = re.search(r'stroke="([^"]+)"', trazo).group(1)
        op = (re.search(r'stroke-opacity="([^"]+)"', trazo) or [None, "1"])[1]
        tinta = f'fill="{col}" fill-opacity="{op}"'
    def filo(d): return f'<path d="{d}" {tinta}/>' if trazo else ""
    p = []
    def g(i, d): p.append(f'<g id="{nombre}{i}">{d}</g>')
    g("", f'<rect x="{x1}" y="{y1}" width="{F}" height="{F}" {relleno}/>')
    g("-top", f'<rect x="{x1}" y="{y0}" width="{F}" height="{F}" {relleno}/>' + filo(f"M{x1},{y0} H{x2} V{y0+1} H{x1} Z"))
    g("-bottom", f'<rect x="{x1}" y="{y2}" width="{F}" height="{F}" {relleno}/>' + filo(f"M{x1},{y2+F-1} H{x2} V{y2+F} H{x1} Z"))
    g("-left", f'<rect x="{x0}" y="{y1}" width="{F}" height="{F}" {relleno}/>' + filo(f"M{x0},{y1} V{y2} H{x0+1} V{y1} Z"))
    g("-right", f'<rect x="{x2}" y="{y1}" width="{F}" height="{F}" {relleno}/>' + filo(f"M{x2+F-1},{y1} V{y2} H{x2+F} V{y1} Z"))
    g("-topleft", f'<path d="M{x0},{y1} A{F},{F} 0 0 1 {x1},{y0} L{x1},{y1} Z" {relleno}/>'
      + filo(f"M{x0},{y1} A{F},{F} 0 0 1 {x1},{y0} V{y0+1} A{q},{q} 0 0 0 {x0+1},{y1} Z"))
    g("-topright", f'<path d="M{x2},{y0} A{F},{F} 0 0 1 {x2+F},{y1} L{x2},{y1} Z" {relleno}/>'
      + filo(f"M{x2},{y0} A{F},{F} 0 0 1 {x2+F},{y1} H{x2+F-1} A{q},{q} 0 0 0 {x2},{y0+1} Z"))
    g("-bottomleft", f'<path d="M{x0},{y2} A{F},{F} 0 0 0 {x1},{y2+F} L{x1},{y2} Z" {relleno}/>'
      + filo(f"M{x0},{y2} A{F},{F} 0 0 0 {x1},{y2+F} V{y2+F-1} A{q},{q} 0 0 1 {x0+1},{y2} Z"))
    g("-bottomright", f'<path d="M{x2},{y2+F} A{F},{F} 0 0 0 {x2+F},{y2} L{x2},{y2} Z" {relleno}/>'
      + filo(f"M{x2},{y2+F} A{F},{F} 0 0 0 {x2+F},{y2} H{x2+F-1} A{q},{q} 0 0 1 {x2},{y2+F-1} Z"))
    return "".join(p)
# Mismo cristal que las tarjetas del escritorio (Cristal.qml) y los desplegables de Plasma: tinte 0.42 y filo al 16 %.
CRISTAL = 'fill="#0e0d10" fill-opacity="0.42"'
FILO = 'stroke="#ffffff" stroke-opacity="0.16" stroke-width="1"'
ACENTO = 'fill="#e2582c" fill-opacity="0.92"'
MENU = 'fill="#141216" fill-opacity="0.90"'
extra = (marco("tinta-menu-normal", 12, MENU, 0, FILO)
         + marco("tinta-item-focused", 7, ACENTO, 100) + marco("tinta-item-pressed", 7, ACENTO, 140)
         + marco("tinta-item-toggled", 7, ACENTO, 180)
         + marco("tinta-tip-normal", 9, 'fill="#141216" fill-opacity="0.92"', 220, FILO))
NADA = 'fill="#000000" fill-opacity="0"'
CLARO = lambda a: f'fill="#ffffff" fill-opacity="{a}"'
FILO_AC = 'stroke="#e2582c" stroke-opacity="0.9" stroke-width="1"'
y = 300
for nombre, F, estados in [
    ("tinta-tb", 8, [("normal", NADA, None), ("focused", CLARO(0.08), None), ("pressed", CLARO(0.14), None), ("toggled", CLARO(0.12), None)]),
    ("tinta-vista", 8, [("normal", NADA, None), ("focused", CLARO(0.07), None), ("pressed", ACENTO, None), ("toggled", ACENTO, None)]),
    ("tinta-boton", 9, [("normal", CLARO(0.07), FILO), ("focused", CLARO(0.12), FILO), ("pressed", CLARO(0.16), FILO),
                        ("toggled", ACENTO, None), ("disabled", CLARO(0.03), None)]),
    ("tinta-campo", 9, [("normal", NADA, 'stroke="#ffffff" stroke-opacity="0.12" stroke-width="1"'),
                        ("focused", NADA, FILO_AC), ("disabled", NADA, None)]),
]:
    for est, relleno, trazo in estados:
        extra += marco(f"{nombre}-{est}", F, relleno, y, trazo); y += 3 * F + 6
svg = open(os.path.join(SRC, "KvDark.svg"), encoding="utf-8").read()
svg = re.sub(r"</svg>\s*$", f'<g id="tinta">{extra}</g></svg>', svg)
open(os.path.join(DST, "TintaGlass.svg"), "w", encoding="utf-8").write(svg)
print("Kvantum TintaGlass construido en", DST)

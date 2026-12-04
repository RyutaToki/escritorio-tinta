# Construye el tema de iconos «Tinta» en iconos/Tinta/. Hereda de Papirus-Dark y solo redibuja lo que se ve:
#   - apps/   los 7 iconos del dock: baldosa de cristal suave con glifo de trazo fino (Claude en naranja)
#   - status/ los de la bandeja, en trazo fino de 22 px que Plasma recolorea con el esquema (ColorScheme-Text)
# Para la bandeja recorre TODOS los nombres que Papirus define para cada familia (batería, Wi-Fi, volumen…)
# y dibuja cada uno según el estado que lleva en el nombre. Así no se cuela ningún icono de Papirus en la bandeja.
#   python3 construir-iconos.py
import os, re, glob, shutil

BASE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "iconos", "Tinta")
PAPIRUS = "/usr/share/icons/Papirus-Dark"
CREMA, ACENTO = "#f3efe9", "#e2582c"

# ======================= Apps del dock (48×48) =======================
# Según el diseño de referencia (~/Descargas/formato de icnos .png): baldosa de cristal translúcida y suave,
# con un glifo pequeño de trazo fino en crema, todo monocromo. Solo Claude lleva la baldosa naranja y la estrella rellena.
def baldosa(glifo, fondo='fill="#ffffff" fill-opacity="0.10"'):
    return f'''<svg xmlns="http://www.w3.org/2000/svg" width="48" height="48" viewBox="0 0 48 48">
<rect x="1.5" y="1.5" width="45" height="45" rx="13" {fondo}/>
<g fill="none" stroke="{CREMA}" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round">{glifo}</g></svg>'''

LLENO = f'fill="{CREMA}" stroke="none"'
NARANJA = 'fill="#e2582c" fill-opacity="0.78"'
APPS = {
    # menú: cuatro cuadrados redondeados
    ("start-here-kde-plasma", "start-here-kde", "start-here"):
        ('<rect x="15" y="15" width="7.5" height="7.5" rx="2.6"/><rect x="25.5" y="15" width="7.5" height="7.5" rx="2.6"/>'
         '<rect x="15" y="25.5" width="7.5" height="7.5" rx="2.6"/><rect x="25.5" y="25.5" width="7.5" height="7.5" rx="2.6"/>', None),
    # archivos: carpeta
    ("org.kde.dolphin", "system-file-manager", "dolphin"):
        ('<path d="M14 18.5a2.5 2.5 0 0 1 2.5-2.5h4.6l2.4 2.6h8a2.5 2.5 0 0 1 2.5 2.5v8.4a2.5 2.5 0 0 1-2.5 2.5h-15A2.5 2.5 0 0 1 14 29.5z"/>', None),
    # navegador: globo
    ("firefox", "web-browser", "internet-web-browser"):
        ('<circle cx="24" cy="24" r="9.5"/><ellipse cx="24" cy="24" rx="4" ry="9.5"/><path d="M14.5 24h19"/>', None),
    # Claude: estrella de cuatro puntas rellena sobre baldosa naranja
    ("tinta-claude",):
        (f'<path d="M24 14.5c.8 5.4 4.1 8.7 9.5 9.5-5.4.8-8.7 4.1-9.5 9.5-.8-5.4-4.1-8.7-9.5-9.5 5.4-.8 8.7-4.1 9.5-9.5z" {LLENO}/>', NARANJA),
    # juegos: mando simplificado (cápsula con una ranura)
    ("steam", "applications-games"):
        ('<rect x="13.5" y="19" width="21" height="10" rx="4"/><path d="M18 24h4.5"/>', None),
    # música: corcheas
    ("pear-desktop", "youtube-music", "com.github.th-ch.youtube-music"):
        ('<path d="M21 30.5V17.5l10-2.5v13"/><circle cx="18.5" cy="30.5" r="2.6"/><circle cx="28.5" cy="28" r="2.6"/>', None),
    # Discord (Vesktop): bocadillo de chat con tres puntos
    ("vesktop", "dev.vencord.Vesktop", "discord", "com.discordapp.Discord"):
        ('<path d="M16.5 15.5h15a3 3 0 0 1 3 3v8.5a3 3 0 0 1-3 3h-8.2l-5 3.8v-3.8h-1.8a3 3 0 0 1-3-3v-8.5a3 3 0 0 1 3-3z"/>'
         '<circle cx="19.5" cy="22.8" r="1.1" fill="#f3efe9" stroke="none"/><circle cx="24" cy="22.8" r="1.1" fill="#f3efe9" stroke="none"/>'
         '<circle cx="28.5" cy="22.8" r="1.1" fill="#f3efe9" stroke="none"/>', None),
    # terminal: indicador y cursor
    ("utilities-terminal", "org.kde.konsole", "konsole"):
        ('<path d="M16 19.5l4.5 4.5-4.5 4.5"/><path d="M24.5 29h7"/>', None),
}

# ======================= Bandeja (22×22, simbólicos) =======================
def sim(cuerpo):
    return ('<svg xmlns="http://www.w3.org/2000/svg" width="22" height="22" viewBox="0 0 22 22">'
            f'<style id="current-color-scheme">.ColorScheme-Text{{color:{CREMA}}}.ColorScheme-Highlight{{color:{ACENTO}}}.ColorScheme-NegativeText{{color:#e5484d}}</style>'
            f'{cuerpo}</svg>')
T = 'class="ColorScheme-Text" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"'
TF = 'class="ColorScheme-Text" fill="currentColor"'
H = 'class="ColorScheme-Highlight" fill="currentColor"'
TACHA = '<path class="ColorScheme-Text" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" d="M4 4l14 14"/>'
APAGADO = ("disabled", "inactive", "offline", "unavailable", "disconnected", "muted", "blocking", "blocked", "none", "missing", "error", "no-route")
def apagado(n): return any(f"-{p}" in n or n.endswith(p) for p in APAGADO)

def bateria(n):
    m = re.search(r"battery-(\d{3})", n); nivel = int(m.group(1)) if m else (100 if "full" in n else 0 if "empty" in n or "missing" in n else 50)
    carga = "charging" in n or "charged" in n
    w = max(0.0, 11.0 * nivel / 100)
    relleno = f'<rect {H if nivel <= 20 and not carga else TF} x="4.5" y="8.5" width="{w:.1f}" height="5" rx="1"/>' if w > 0.3 else ""
    rayo = '<path class="ColorScheme-Highlight" fill="currentColor" d="M11.6 6.2 8.4 11.4h2.4l-.6 4.4 3.2-5.2H11z"/>' if carga else ""
    return sim(f'<rect {T} x="2.75" y="6.75" width="14.5" height="8.5" rx="2.25"/><path {T} d="M19.25 9.5v3"/>{relleno}{rayo}')

def volumen(n):
    alt = '<path class="ColorScheme-Text" fill="currentColor" d="M3 8.5h3l4-3.5v12l-4-3.5H3z"/>'
    if "muted" in n or "zero" in n:
        return sim(alt + f'<path {T} d="M14 8.5l5 5M19 8.5l-5 5"/>')
    ondas = {"low": 1, "medium": 2, "high": 3}
    k = next((v for c, v in ondas.items() if c in n), 3)
    arcos = ["M13 9a3 3 0 0 1 0 4", "M15 7a6 6 0 0 1 0 8", "M17 5a9 9 0 0 1 0 12"][:k]
    aviso = '<circle class="ColorScheme-Highlight" fill="currentColor" cx="18.5" cy="4" r="2"/>' if ("danger" in n or "warning" in n) else ""
    return sim(alt + "".join(f'<path {T} d="{a}"/>' for a in arcos) + aviso)

def wifi(n):
    m = re.search(r"wireless-(\d+)", n)
    señal = {"excellent": 100, "good": 75, "ok": 50, "low": 25, "weak": 25, "none": 0}
    s = int(m.group(1)) if m else next((v for c, v in señal.items() if f"signal-{c}" in n), 100)
    barras = 0 if s == 0 else 1 if s <= 20 else 2 if s <= 40 else 3 if s <= 70 else 4
    if apagado(n) and not m: barras = 0
    arcos = ["M9.4 15.4a2.3 2.3 0 0 1 3.2 0", "M7.3 13.2a5.3 5.3 0 0 1 7.4 0", "M5.1 11a8.4 8.4 0 0 1 11.8 0", "M2.9 8.8a11.5 11.5 0 0 1 16.2 0"]
    cuerpo = '<circle class="ColorScheme-Text" fill="currentColor" cx="11" cy="17.3" r="1.2"/>'
    for i, a in enumerate(arcos):
        cuerpo += f'<path {T} d="{a}"' + ('' if i < barras else ' stroke-opacity="0.28"') + '/>'
    if "locked" in n or "secure" in n:
        cuerpo += f'<rect {H} x="15" y="14" width="5" height="4" rx="1"/><path class="ColorScheme-Highlight" fill="none" stroke="currentColor" stroke-width="1.2" d="M16.2 14v-1.2a1.3 1.3 0 0 1 2.6 0V14"/>'
    if "limited" in n or "no-route" in n:
        cuerpo += '<circle class="ColorScheme-Highlight" fill="currentColor" cx="18" cy="16" r="2"/>'
    if "disconnected" in n or "offline" in n or "error" in n:
        cuerpo += TACHA
    return sim(cuerpo)

def cable(n):
    c = f'<rect {T} x="5.75" y="3.75" width="10.5" height="8.5" rx="2"/><path {T} d="M8.5 7v2M11 7v2M13.5 7v2M11 12.5v5.5M6 18h10"/>'
    return sim(c + (TACHA if apagado(n) else ""))

def bt(n):
    op = ' stroke-opacity="0.45"' if apagado(n) else ""
    c = f'<path {T}{op} d="M6.5 7.5l9 7-4.5 3.75v-14.5l4.5 3.75-9 7"/>'
    if "activated" in n or "paired" in n or "active" in n and "inactive" not in n:
        c += '<circle class="ColorScheme-Highlight" fill="currentColor" cx="17.5" cy="17.5" r="1.8"/>'
    return sim(c + (TACHA if "disabled" in n else ""))

def campana(n):
    c = f'<path {T} d="M6 15V10a5 5 0 0 1 10 0v5l1.5 1.5h-13zM9.3 18.5a1.9 1.9 0 0 0 3.4 0"/>'
    if "disabled" in n: c += TACHA
    elif "new" in n or ("active" in n and "inactive" not in n):
        c += '<circle class="ColorScheme-Highlight" fill="currentColor" cx="16.5" cy="5.5" r="2.5"/>'
    return sim(c)

def portapapeles(n):
    return sim(f'<rect {T} x="5.25" y="4.75" width="11.5" height="14" rx="2.5"/><rect {T} x="8.25" y="3" width="5.5" height="3.2" rx="1.2"/><path {T} d="M8.5 10.5h5M8.5 14h3.5"/>')

def unidad(n):
    return sim(f'<rect {T} x="3.75" y="7.25" width="14.5" height="8" rx="2.25"/><path {T} d="M6.5 11.25h4"/><circle class="ColorScheme-Highlight" fill="currentColor" cx="15" cy="11.25" r="1.2"/>')

def sol(n):
    r = 2.6 if "low" in n else 3.2
    rayos = "".join(f'<path {T} d="M{11+6.2*c:.2f} {11+6.2*s:.2f}L{11+8*c:.2f} {11+8*s:.2f}"/>'
                    for c, s in [(1,0),(0.707,0.707),(0,1),(-0.707,0.707),(-1,0),(-0.707,-0.707),(0,-1),(0.707,-0.707)])
    return sim(f'<circle {T} cx="11" cy="11" r="{r}"/>' + ("" if "low" in n else rayos))

def movil(n):
    return sim(f'<rect {T} x="6.25" y="3.25" width="9.5" height="15.5" rx="2.25"/><path {T} d="M9.5 15.75h3"/>')

def actualizar(n):
    punto = "" if "none" in n or "inactive" in n else '<circle class="ColorScheme-Highlight" fill="currentColor" cx="17" cy="5" r="2.3"/>'
    return sim(f'<path {T} d="M16.5 11a5.5 5.5 0 1 1-1.6-3.9M15.5 4v3.5H12"/>' + punto)

def flecha(n):
    d = "M6 13.5l5-5 5 5" if "up" in n else "M6 8.5l5 5 5-5"
    return sim(f'<path {T} d="{d}"/>')

FAMILIAS = [  # (patrón glob, dibujante); el primero que encaje gana
    ("battery-*", bateria), ("audio-volume-*", volumen), ("network-wireless*", wifi), ("network-wired*", cable),
    ("network-bluetooth*", bt), ("bluetooth*", bt), ("notification*", campana), ("klipper*", portapapeles),
    ("device-notifier*", unidad), ("brightness*", sol), ("kdeconnect*", movil), ("update*", actualizar),
    ("brightness-high", sol), ("brightness-medium", sol), ("brightness-low", sol),
    ("arrow-up", flecha), ("arrow-down", flecha), ("arrow-up-symbolic", flecha), ("arrow-down-symbolic", flecha),
]

def nombres_papirus(patron):
    vistos = set()
    for d in ("22x22/panel", "22x22/status", "22x22/devices", "22x22/apps", "22x22/actions", "symbolic/status", "symbolic/devices", "symbolic/actions"):
        for f in glob.glob(os.path.join(PAPIRUS, d, patron + ".svg")):
            vistos.add(os.path.basename(f)[:-4])
    return vistos

# ======================= Escritura =======================
# Sin Papirus instalado solo se regeneran las apps: bandeja y carpetas salen de Papirus, y borrarlas
# dejaría el tema sin ellas (se conservan las que ya hay en el repo).
CON_PAPIRUS = os.path.isdir(PAPIRUS)
if CON_PAPIRUS:
    shutil.rmtree(BASE, ignore_errors=True)
else:
    shutil.rmtree(os.path.join(BASE, "apps"), ignore_errors=True)
for sub in ("apps", "status"): os.makedirs(os.path.join(BASE, sub), exist_ok=True)
n_apps = n_status = 0
for nombres, (glifo, fondo) in APPS.items():
    svg = baldosa(glifo, fondo) if fondo else baldosa(glifo)
    for nom in nombres:
        open(os.path.join(BASE, "apps", nom + ".svg"), "w").write(svg); n_apps += 1
hechos = set()
if not CON_PAPIRUS: FAMILIAS = []
for patron, dibujar in FAMILIAS:
    for nom in sorted(nombres_papirus(patron) | ({patron} if "*" not in patron else set())):
        if nom in hechos: continue
        base = nom[:-9] if nom.endswith("-symbolic") else nom
        svg = dibujar(base)
        for v in {nom, base, base + "-symbolic"}:
            if v not in hechos:
                open(os.path.join(BASE, "status", v + ".svg"), "w").write(svg); hechos.add(v); n_status += 1
# ---- Carpetas: las grafito de Papirus («black») con los tonos de Tinta y el símbolo en naranja ----
COLOR_CARPETA = {"#3f3f3f": "#26222a", "#4f4f4f": "#36303b", "#dcdcdc": "#f3efe9", "#c2c2c2": "#e2582c"}
TAMANOS = [16, 22, 24, 32, 48, 64] if CON_PAPIRUS else []
n_carpetas = 0
for t in TAMANOS:
    dst = os.path.join(BASE, f"places-{t}"); shutil.rmtree(dst, ignore_errors=True); os.makedirs(dst)
    src = f"/usr/share/icons/Papirus/{t}x{t}/places"
    for e in glob.glob(f"{PAPIRUS}/{t}x{t}/places/*.svg"):
        destino = os.path.basename(os.path.realpath(e))
        m = re.match(r"(folder|user)-blue", destino)
        if not m: continue
        negra = os.path.join(src, destino.replace(m.group(0), m.group(1) + "-black", 1))
        if not os.path.exists(negra): continue
        svg = open(os.path.realpath(negra)).read()
        for a, b in COLOR_CARPETA.items(): svg = re.sub(a, b, svg, flags=re.I)
        open(os.path.join(dst, os.path.basename(e)), "w").write(svg); n_carpetas += 1
CARPETAS = "".join(f"\n[places-{t}]\nSize={t}\nType=Fixed\nContext=Places\n" for t in TAMANOS)
if CON_PAPIRUS: open(os.path.join(BASE, "index.theme"), "w").write("""[Icon Theme]
Name=Tinta
Comment=Iconos del escritorio Tinta (sobre Papirus-Dark)
Inherits=Papirus-Dark,breeze-dark,hicolor
Directories=apps,status,""" + ",".join(f"places-{t}" for t in TAMANOS) + """

[apps]
Size=48
MinSize=16
MaxSize=512
Type=Scalable
Context=Applications

[status]
Size=22
MinSize=8
MaxSize=512
Type=Scalable
Context=Status
""" + CARPETAS)
print(f"Iconos Tinta: {n_apps} de apps, {n_status} de bandeja y {n_carpetas} carpetas en {BASE}")

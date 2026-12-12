#!/usr/bin/env python3
"""Crono Elden — cronómetro de speedrun estilo LiveSplit con atajos de teclado.

Teclas globales (se leen del teclado aunque el juego tenga el foco):
  F5 iniciar / split   F6 deshacer split   F7 saltar split
  F9 pausa             F10 reiniciar (guarda PB y oros)
Clic derecho en la ventana: editar splits, escala, etc.
Se cambian en ~/.local/share/crono-elden/config.json
"""
import fcntl, json, os, random, struct, subprocess, sys, time, glob

from PySide6.QtCore import Qt, QTimer, QSocketNotifier, QRectF, QPointF, QProcess
from PySide6.QtGui import (QRadialGradient, QPainter, QColor, QFont, QPen, QBrush, QPainterPath,
                           QImage, QLinearGradient, QAction, QFontMetrics)
from PySide6.QtWidgets import (QApplication, QWidget, QMenu, QInputDialog,
                               QMessageBox)

DIR = os.path.expanduser("~/.local/share/crono-elden")
F_SPLITS = os.path.join(DIR, "splits.json")
F_CONFIG = os.path.join(DIR, "config.json")

# ---------------------------------------------------------------- colores
# Paleta Tinta (tema del escritorio): acento #e2582c, fondos #18161b/#0e0d10, texto #f3efe9.
# Verde/rojo/oro se mantienen porque en speedrun significan adelante/detrás/mejor segmento.
C_ACENTO = QColor(226, 88, 44)
C_ACENTO_CLARO = QColor(240, 138, 93)
C_ACENTO_OSCURO = QColor(156, 68, 38)
C_ADELANTE_GANA = QColor(76, 201, 120)
C_ADELANTE_PIERDE = QColor(140, 214, 160)
C_ATRAS_GANA = QColor(232, 128, 110)
C_ATRAS_PIERDE = QColor(230, 62, 48)
C_ORO = QColor(242, 196, 82)
C_TEXTO = QColor(243, 239, 233)
C_GRIS = QColor(185, 177, 168)
C_TENUE = QColor(122, 114, 108)
C_AMARILLO = C_ACENTO_CLARO
C_LINEA = QColor(243, 239, 233, 34)

# ---------------------------------------------------------------- evdev
EV_KEY, EV_ABS = 1, 3
FMT_EV = "llHHi"
TAM_EV = struct.calcsize(FMT_EV)

KEYS = {"F1": 59, "F2": 60, "F3": 61, "F4": 62, "F5": 63, "F6": 64, "F7": 65,
        "F8": 66, "F9": 67, "F10": 68, "F11": 87, "F12": 88, "INSERT": 110,
        "HOME": 102, "END": 107, "PAGEUP": 104, "PAGEDOWN": 109, "PAUSE": 119,
        "KP0": 82, "KP1": 79, "KP2": 80, "KP3": 81, "KP5": 76, "KP8": 72,
        "SCROLLLOCK": 70}


def _ioc(d, nr, size):
    return (d << 30) | (size << 16) | (ord("E") << 8) | nr


def _bits(fd, ev, n):
    b = bytearray(n // 8 + 1)
    try:
        fcntl.ioctl(fd, _ioc(2, 0x20 + ev, len(b)), b)
    except OSError:
        return set()
    return {i for i in range(n) if b[i // 8] >> (i % 8) & 1}


def _nombre(fd):
    b = bytearray(256)
    try:
        fcntl.ioctl(fd, _ioc(2, 0x06, 256), b)
    except OSError:
        return ""
    return b.split(b"\0", 1)[0].decode(errors="replace")


def _absinfo(fd, code):
    b = bytearray(24)
    try:
        fcntl.ioctl(fd, _ioc(2, 0x40 + code, 24), b)
    except OSError:
        return (0, -32768, 32767)
    v = struct.unpack("6i", b)
    return v[0], v[1], v[2]


class Entradas:
    """Lee los teclados por evdev para los atajos globales."""

    def __init__(self, al_tecla, al_cambio):
        self.al_tecla = al_tecla
        self.al_cambio = al_cambio
        self.dispositivos = {}  # ruta -> (fd, notifier, tipo)
        self.escanear()
        self.t = QTimer()
        self.t.timeout.connect(self.escanear)
        self.t.start(3000)

    def escanear(self):
        for ruta in sorted(glob.glob("/dev/input/event*")):
            if ruta in self.dispositivos or not os.access(ruta, os.R_OK):
                continue
            try:
                fd = os.open(ruta, os.O_RDONLY | os.O_NONBLOCK)
            except OSError:
                continue
            nombre = _nombre(fd)
            teclas = _bits(fd, EV_KEY, 0x300)
            tipo = None
            if 30 in teclas and 63 in teclas and "ydotool" not in nombre:
                tipo = "teclado"
            if not tipo:
                os.close(fd)
                continue
            sn = QSocketNotifier(fd, QSocketNotifier.Read)
            sn.activated.connect(lambda *_a, r=ruta: self.leer(r))
            self.dispositivos[ruta] = (fd, sn, tipo)
        self.al_cambio()

    def cerrar(self, ruta):
        fd, sn, tipo = self.dispositivos.pop(ruta)
        sn.setEnabled(False)
        os.close(fd)
        self.al_cambio()

    def leer(self, ruta):
        fd, _sn, tipo = self.dispositivos[ruta]
        try:
            datos = os.read(fd, TAM_EV * 64)
        except BlockingIOError:
            return
        except OSError:
            self.cerrar(ruta)
            return
        if not datos:
            self.cerrar(ruta)
            return
        for i in range(0, len(datos) - TAM_EV + 1, TAM_EV):
            _s, _u, t, c, v = struct.unpack_from(FMT_EV, datos, i)
            if t == EV_KEY and v == 1:
                self.al_tecla(c)


# ---------------------------------------------------------------- IGT
LECTOR = os.path.join(DIR, "igt", "crono-igt")


class LectorIGT:
    """Habla con crono-igt, que lee el tiempo de partida de la memoria del juego."""

    def __init__(self, al_igt):
        self.al_igt = al_igt
        self.estado = "apagado"
        self.igt = None
        self.p = QProcess()
        self.p.readyReadStandardOutput.connect(self.leer)
        self.p.start(LECTOR, [])

    def orden(self, txt):
        if self.p.state() == QProcess.Running:
            self.p.write((txt + "\n").encode())

    def leer(self):
        ultimo = None
        try:
            while self.p.canReadLine():
                ultimo = bytes(self.p.readLine()).decode().strip()
        except RuntimeError:
            return
        if not ultimo:
            return
        if ultimo.startswith("igt "):
            self.estado = "ok"
            self.igt = int(ultimo[4:])
        else:
            self.estado = ultimo
        self.al_igt()


# ---------------------------------------------------------------- formato
def fmt(ms, dec=2, signo=False):
    if ms is None:
        return "-"
    neg = ms < 0
    ms = abs(ms)
    h, r = divmod(int(ms), 3600000)
    m, r = divmod(r, 60000)
    s, r = divmod(r, 1000)
    if h:
        t = f"{h}:{m:02d}:{s:02d}"
    elif m:
        t = f"{m}:{s:02d}"
    else:
        t = f"{s}"
    if dec:
        t += "." + f"{r:03d}"[:dec]
    if signo:
        t = ("−" if neg else "+") + t
    elif neg:
        t = "−" + t
    return t


def fmt_delta(ms):
    if ms is None:
        return ""
    return fmt(ms, 1 if abs(ms) < 60000 else 0, signo=True)


# ---------------------------------------------------------------- datos
SPLITS_DEFECTO = {
    "juego": "ELDEN RING",
    "categoria": "Any%",
    "intentos": 0,
    "segmentos": [{"nombre": n, "pb": None, "oro": None}
                  for n in ("Melina", "Millicent", "Dectus R", "END")],
}
CONFIG_DEFECTO = {
    "escala": 1.5,
    "pantalla": "DP-2",            # monitor de arriba
    "esquina": "arriba-derecha",   # arriba|abajo - izquierda|derecha
    "margen": 12,
    "tiempo": "igt",            # igt = tiempo de partida del juego, rta = tiempo real
    "inicio_automatico": True,  # con igt: empieza solo al crear personaje (IGT 0 → >0)
    "filas_visibles": 8,
    "siempre_encima": True,
    "teclas": {"split": "F5", "deshacer": "F6", "saltar": "F7",
               "pausa": "F9", "reiniciar": "F10"},
}


def cargar(ruta, defecto):
    try:
        with open(ruta) as f:
            d = json.load(f)
        for k, v in defecto.items():
            d.setdefault(k, v)
        return d
    except (OSError, ValueError):
        return json.loads(json.dumps(defecto))


def guardar(ruta, d):
    os.makedirs(DIR, exist_ok=True)
    tmp = ruta + ".tmp"
    with open(tmp, "w") as f:
        json.dump(d, f, indent=2, ensure_ascii=False)
    os.replace(tmp, ruta)


# ---------------------------------------------------------------- ventana
ANCHO = 240
RADIO = 10  # px reales; igual que CornerRadius de Better Blur DX y las esquinas de KWin


class Crono(QWidget):
    def __init__(self):
        super().__init__()
        self.cfg = cargar(F_CONFIG, CONFIG_DEFECTO)
        self.datos = cargar(F_SPLITS, SPLITS_DEFECTO)
        guardar(F_CONFIG, self.cfg)
        self.setWindowTitle("Crono Elden")
        flags = Qt.FramelessWindowHint | Qt.Window
        if self.cfg["siempre_encima"]:
            flags |= Qt.WindowStaysOnTopHint
        self.setWindowFlags(flags)
        self.setAttribute(Qt.WA_TranslucentBackground)
        self.reiniciar_estado()
        self._arrastre = None
        self._fondo = None
        self.entradas = Entradas(self.tecla, self.update)
        self.igt_run = 0
        self.lector = LectorIGT(self.al_igt) if os.access(LECTOR, os.X_OK) else None
        self.t = QTimer(self)
        self.t.timeout.connect(self.tick)
        self.t.start(16)
        self.aplicar_escala()

    # ---------- estado de la carrera
    def reiniciar_estado(self):
        self.estado = "parado"  # parado | corriendo | pausa | fin
        self.inicio = 0.0
        self.pausado_en = 0.0
        self.actual = 0
        self.tiempos = [None] * len(self.segs)

    @property
    def segs(self):
        return self.datos["segmentos"]

    def modo_igt(self):
        return self.cfg["tiempo"] == "igt" and self.lector is not None

    def al_igt(self):
        l = self.lector
        if (self.modo_igt() and self.estado == "parado" and self.cfg["inicio_automatico"]
                and l.estado == "ok" and 0 < l.igt < 150):
            l.orden("zero")
            l.igt = 0
            self.acc_split()
        if l.estado == "ok" and self.estado in ("corriendo", "pausa"):
            self.igt_run = l.igt
        self.update()

    def ahora(self):
        if self.estado == "parado":
            # con IGT, parado muestra el tiempo de la partida cargada (F5 empieza desde ahí)
            if self.modo_igt() and self.lector.estado == "ok":
                return self.lector.igt or 0
            return 0
        if self.modo_igt() and self.estado != "fin":
            return self.igt_run
        if self.estado == "pausa":
            return (self.pausado_en - self.inicio) * 1000
        if self.estado == "fin":
            return self.tiempos[-1] or 0
        return (time.monotonic() - self.inicio) * 1000

    def tecla(self, codigo):
        t = self.cfg["teclas"]
        acc = {KEYS.get(v.upper()): k for k, v in t.items()}
        a = acc.get(codigo)
        if a:
            getattr(self, "acc_" + a)()
            self.update()

    def acc_split(self):
        if self.estado == "parado":
            self.estado = "corriendo"
            self.inicio = time.monotonic()
            if self.modo_igt():
                self.igt_run = self.lector.igt if self.lector.estado == "ok" else 0
                self.lector.orden("run")
            self.datos["intentos"] += 1
            guardar(F_SPLITS, self.datos)
        elif self.estado == "corriendo":
            self.tiempos[self.actual] = self.ahora()
            self.actual += 1
            if self.actual >= len(self.segs):
                self.estado = "fin"
                if self.lector:
                    self.lector.orden("stop")
                self.guardar_carrera()
        elif self.estado == "pausa":
            self.acc_pausa()

    def acc_deshacer(self):
        if self.estado == "fin":
            fin = self.tiempos[-1]
            self.estado = "corriendo"
            self.inicio = time.monotonic() - fin / 1000
            if self.modo_igt():
                self.lector.orden("run")
        if self.estado in ("corriendo", "pausa") and self.actual > 0:
            self.actual -= 1
            self.tiempos[self.actual] = None

    def acc_saltar(self):
        if self.estado == "corriendo" and self.actual < len(self.segs) - 1:
            self.tiempos[self.actual] = None
            self.actual += 1

    def acc_pausa(self):
        if self.modo_igt():
            return  # con el tiempo de partida, el juego ya decide cuándo corre
        if self.estado == "corriendo":
            self.estado = "pausa"
            self.pausado_en = time.monotonic()
        elif self.estado == "pausa":
            self.inicio += time.monotonic() - self.pausado_en
            self.estado = "corriendo"

    def acc_reiniciar(self):
        if self.estado != "parado":
            self.guardar_carrera()
        if self.lector:
            self.lector.orden("stop")
        self.reiniciar_estado()

    def guardar_carrera(self):
        prev = 0
        for i, s in enumerate(self.segs):
            t = self.tiempos[i]
            if t is None:
                prev = None
                continue
            if prev is not None:
                seg = t - prev
                if s["oro"] is None or seg < s["oro"]:
                    s["oro"] = seg
            prev = t
        if any(t is not None for t in self.tiempos):
            # la última carrera (aunque se reinicie a medias) sirve de comparación sin PB
            for i, s in enumerate(self.segs):
                s["ultima"] = self.tiempos[i]
        fin = self.tiempos[-1]
        pb = self.segs[-1]["pb"]
        if fin is not None and (pb is None or fin < pb):
            for i, s in enumerate(self.segs):
                s["pb"] = self.tiempos[i]
        guardar(F_SPLITS, self.datos)

    # ---------- cálculos de comparación
    def hay_pb(self):
        return self.segs[-1]["pb"] is not None

    def comp(self, i):
        """Tiempo con el que se compara el split i: el PB, o la última carrera si no hay PB."""
        s = self.segs[i]
        return s["pb"] if self.hay_pb() else s.get("ultima")

    def delta(self, i):
        t, pb = self.tiempos[i], self.comp(i)
        return None if t is None or pb is None else t - pb

    def anterior(self, i):
        """Tiempo del split anterior válido (o 0) y su índice."""
        for j in range(i - 1, -1, -1):
            if self.tiempos[j] is not None:
                return self.tiempos[j], j
        return 0, -1

    def pb_anterior(self, j):
        return 0 if j < 0 else self.comp(j)

    def es_oro(self, i):
        t = self.tiempos[i]
        if t is None:
            return False
        prev, j = self.anterior(i)
        if j != i - 1:
            return False
        oro = self.segs[i]["oro"]
        return oro is None or (t - prev) < oro

    def color_delta(self, i):
        d = self.delta(i)
        if d is None:
            return C_ORO if self.es_oro(i) else C_TEXTO
        if self.es_oro(i):
            return C_ORO
        prev, j = self.anterior(i)
        pd = None
        if j >= 0:
            pd = self.delta(j)
        elif j == -1:
            pd = 0
        gana = pd is None or d <= pd
        if d < 0:
            return C_ADELANTE_GANA if gana else C_ADELANTE_PIERDE
        return C_ATRAS_GANA if gana else C_ATRAS_PIERDE

    def segmento_previo(self):
        """Tiempo ganado/perdido en el último segmento completado."""
        i = self.actual - 1
        if i < 0 or self.tiempos[i] is None:
            return None, C_TEXTO
        prev, j = self.anterior(i)
        pbp = self.pb_anterior(j)
        pb = self.comp(i)
        if pb is None or pbp is None:
            return None, C_TEXTO
        d = (self.tiempos[i] - prev) - (pb - pbp)
        if self.es_oro(i):
            return d, C_ORO
        return d, (C_ADELANTE_GANA if d < 0 else C_ATRAS_PIERDE)

    def suma_mejores(self, desde=0):
        tot = 0
        for s in self.segs[desde:]:
            if s["oro"] is None:
                return None
            tot += s["oro"]
        return tot

    def mejor_posible(self):
        if self.estado == "parado":
            return self.suma_mejores()
        if self.estado == "fin":
            return self.tiempos[-1]
        prev, _ = self.anterior(self.actual)
        resto = self.suma_mejores(self.actual)
        if resto is None:
            return None
        oro_act = self.segs[self.actual]["oro"] or 0
        return max(prev + oro_act, self.ahora()) + resto - oro_act

    def color_timer(self):
        if self.estado == "parado":
            return C_GRIS
        if self.estado == "pausa":
            return C_GRIS
        if self.estado == "fin":
            fin, pb = self.tiempos[-1], self.segs[-1]["pb"]
            if pb is None or fin <= pb:
                return C_ORO
            return C_ATRAS_PIERDE
        pb = self.comp(self.actual)
        if pb is None:
            return C_ADELANTE_GANA
        return C_ADELANTE_GANA if self.ahora() < pb else C_ATRAS_PIERDE

    # ---------- bucle
    def tick(self):
        if self.estado == "corriendo":
            self.update()

    # ---------- geometría
    def alto_base(self):
        filas = min(self.cfg["filas_visibles"], len(self.segs))
        return 62 + 20 + 20 + 74 + 6 + filas * 21 + 6 + 22 + 6 + 4

    def aplicar_escala(self):
        e = self.cfg["escala"]
        self.setFixedSize(int(ANCHO * e), int(self.alto_base() * e))
        self._fondo = None
        self.colocar()

    def colocar(self):
        """En Wayland una app no puede moverse sola: escribe una regla de KWin que fija la
        ventana en la esquina elegida y siempre por encima de las demás."""
        if QApplication.platformName() == "offscreen":
            return
        pant = next((sc for sc in QApplication.screens() if sc.name() == self.cfg["pantalla"]),
                    QApplication.primaryScreen())
        g, m = pant.geometry(), self.cfg["margen"]
        v, h = (self.cfg["esquina"].split("-") + ["derecha"])[:2]
        x = g.right() + 1 - self.width() - m if h == "derecha" else g.left() + m
        y = g.bottom() + 1 - self.height() - m if v == "abajo" else g.top() + m
        regla = {"Description": "Crono Elden (esquina y encima)", "wmclass": "crono-elden",
                 "wmclassmatch": "1", "wmclasscomplete": "false",
                 "position": f"{x},{y}", "positionrule": "2",
                 "above": "true", "aboverule": "2"}
        try:
            for k, val in regla.items():
                subprocess.run(["kwriteconfig6", "--file", "kwinrulesrc", "--group", "crono-elden",
                                "--key", k, val], check=True)
            r = subprocess.run(["kreadconfig6", "--file", "kwinrulesrc", "--group", "General",
                                "--key", "rules"], capture_output=True, text=True).stdout.strip()
            ids = [i for i in r.split(",") if i]
            if "crono-elden" not in ids:
                ids.append("crono-elden")
            subprocess.run(["kwriteconfig6", "--file", "kwinrulesrc", "--group", "General",
                            "--key", "rules", ",".join(ids)], check=True)
            subprocess.run(["kwriteconfig6", "--file", "kwinrulesrc", "--group", "General",
                            "--key", "count", str(len(ids))], check=True)
            subprocess.Popen(["qdbus6", "org.kde.KWin", "/KWin", "reconfigure"],
                             stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        except (OSError, subprocess.CalledProcessError):
            pass

    def cambiar_esquina(self, v):
        self.cfg["esquina"] = v
        guardar(F_CONFIG, self.cfg)
        self.colocar()

    def cambiar_pantalla(self, v):
        self.cfg["pantalla"] = v
        guardar(F_CONFIG, self.cfg)
        self.colocar()
        self.update()

    # ---------- dibujo
    def fondo(self):
        if self._fondo is not None and self._fondo.size() == self.size():
            return self._fondo
        img = QImage(self.size(), QImage.Format_ARGB32_Premultiplied)
        img.fill(Qt.transparent)
        p = QPainter(img)
        p.setRenderHint(QPainter.Antialiasing)
        e = self.cfg["escala"]
        r = QRectF(0.5, 0.5, self.width() - 1, self.height() - 1)
        g = QLinearGradient(0, 0, 0, self.height())
        # translúcido: el desenfoque de KWin (Better Blur DX) se ve por detrás, como en el dock
        g.setColorAt(0, QColor(24, 22, 27, 150))
        g.setColorAt(1, QColor(14, 13, 16, 185))
        p.setPen(QPen(QColor(243, 239, 233, 22), 1))
        p.setBrush(g)
        p.drawRoundedRect(r, RADIO, RADIO)
        # brillo de acento muy suave detrás del tiempo
        rg = QRadialGradient(QPointF(self.width() * 0.85, 0), 90 * e)
        rg.setColorAt(0, QColor(226, 88, 44, 40))
        rg.setColorAt(1, QColor(226, 88, 44, 0))
        path = QPainterPath()
        path.addRoundedRect(r, RADIO, RADIO)
        p.setClipPath(path)
        p.fillRect(QRectF(0, 0, self.width(), self.height()), rg)
        p.end()
        self._fondo = img
        return img

    def fuente(self, px, peso=QFont.DemiBold, familia="Inter Display"):
        f = QFont(familia)
        f.setPixelSize(max(1, int(px)))
        f.setWeight(peso)
        f.setFeature(QFont.Tag("tnum"), 1)  # cifras del mismo ancho: el tiempo no baila
        return f

    def texto(self, p, x, y, w, h, s, px, color, alin=Qt.AlignLeft, sombra=True,
              peso=QFont.DemiBold):
        p.setFont(self.fuente(px, peso))
        r = QRectF(x, y, w, h)
        if sombra:
            p.setPen(QColor(0, 0, 0, 120))
            p.drawText(r.translated(0, 1), alin | Qt.AlignVCenter, s)
        p.setPen(color)
        p.drawText(r, alin | Qt.AlignVCenter, s)

    def paintEvent(self, _ev):
        p = QPainter(self)
        p.setRenderHint(QPainter.Antialiasing)
        p.setRenderHint(QPainter.TextAntialiasing)
        p.drawImage(0, 0, self.fondo())
        e = self.cfg["escala"]
        p.scale(e, e)
        W = ANCHO
        y = 0

        # --- timer principal
        ms = self.ahora()
        txt = fmt(ms, 2)
        ent, dec = txt.rsplit(".", 1)
        col = self.color_timer()
        f_dec = self.fuente(30, QFont.Bold)
        wd = QFontMetrics(f_dec).horizontalAdvance("." + dec)
        # el tamaño baja si el tiempo (con horas) no cabe
        px = 50
        while px > 30 and QFontMetrics(self.fuente(px, QFont.Bold)).horizontalAdvance(ent) > W - 22 - wd:
            px -= 2
        self.texto(p, 4, y + 2 + (50 - px) * 0.6, W - 10 - wd, 58, ent, px, col, Qt.AlignRight,
                   peso=QFont.Bold)
        self.texto(p, W - 8 - wd, y + 12, wd + 4, 50, "." + dec, 30, col, Qt.AlignLeft,
                   peso=QFont.Bold)
        self.texto(p, 12, y + 6, 120, 14, self.etiqueta_modo(), 10, C_ACENTO_CLARO, sombra=False)
        y += 62

        # --- PB y tiempo del segmento
        if self.hay_pb() or all(x.get("ultima") is None for x in self.segs):
            etiqueta = f"PB: {fmt(self.segs[-1]['pb'], 3)}"
        else:
            etiqueta = "vs. última carrera"
        self.texto(p, 8, y, 160, 20, etiqueta, 14, C_TEXTO)
        if self.estado in ("corriendo", "pausa"):
            prev, _ = self.anterior(self.actual)
            segt = ms - prev
        else:
            segt = None
        self.texto(p, 100, y, W - 108, 20, fmt(segt, 1) if segt is not None else "",
                   14, C_AMARILLO, Qt.AlignRight)
        y += 20

        # --- Previous segment
        d, c = self.segmento_previo()
        self.texto(p, 8, y, 160, 20, "Previous Segment", 14, C_TEXTO)
        self.texto(p, 120, y, W - 128, 20, fmt_delta(d) if d is not None else "-",
                   14, c, Qt.AlignRight)
        y += 22

        # --- gráfica
        self.grafica(p, QRectF(6, y, W - 12, 70))
        y += 76

        # --- splits
        p.setPen(QPen(C_LINEA, 1))
        p.drawLine(QPointF(6, y), QPointF(W - 6, y))
        y += 4
        n = len(self.segs)
        filas = min(self.cfg["filas_visibles"], n)
        visibles = filas - 1 if n > 1 else 1
        cuerpo = list(range(n - 1)) if n > 1 else [0]
        foco = min(self.actual, n - 1)
        ini = max(0, min(foco - visibles + 2, len(cuerpo) - visibles))
        ini = max(0, ini)
        indices = cuerpo[ini:ini + visibles]
        for i in indices:
            self.fila(p, y, i)
            y += 21
        if n > 1:
            p.setPen(QPen(C_LINEA, 1))
            p.drawLine(QPointF(6, y + 1), QPointF(W - 6, y + 1))
            y += 3
            self.fila(p, y, n - 1)
            y += 21
        y += 3

        # --- Best possible time
        p.setPen(QPen(C_LINEA, 1))
        p.drawLine(QPointF(6, y), QPointF(W - 6, y))
        self.texto(p, 8, y + 2, 160, 20, "Best Possible Time", 14, C_TEXTO)
        self.texto(p, 120, y + 2, W - 128, 20, fmt(self.mejor_posible(), 0),
                   15, C_AMARILLO, Qt.AlignRight)
        p.end()

    def etiqueta_modo(self):
        if self.cfg["tiempo"] != "igt":
            return "TIEMPO REAL"
        if not self.lector:
            return "IGT: falta lector"
        return {"ok": "IGT", "menu": "IGT · menú", "nojuego": "IGT · juego cerrado",
                "nojuego-corre": "IGT · juego cerrado", "nopatron": "IGT · versión no reconocida",
                "sinpermiso": "IGT · falta permiso", "apagado": "IGT · …"}.get(
                    self.lector.estado, "IGT")

    def fila(self, p, y, i):
        W = ANCHO
        s = self.segs[i]
        if i == self.actual and self.estado in ("corriendo", "pausa"):
            g = QLinearGradient(0, y, 0, y + 20)
            g = QLinearGradient(4, 0, W - 4, 0)
            g.setColorAt(0, QColor(226, 88, 44, 150))
            g.setColorAt(1, QColor(156, 68, 38, 70))
            p.setPen(Qt.NoPen)
            p.setBrush(g)
            p.drawRoundedRect(QRectF(4, y, W - 8, 20), 5, 5)
            p.setBrush(Qt.NoBrush)
        self.texto(p, 8, y, 110, 20, s["nombre"], 14, C_TEXTO)
        t = self.tiempos[i]
        if t is not None:
            self.texto(p, 76, y, 70, 20, fmt_delta(self.delta(i)), 14,
                       self.color_delta(i), Qt.AlignRight)
            self.texto(p, 150, y, W - 158, 20, fmt(t, 3), 14, C_TEXTO, Qt.AlignRight)
        else:
            if i == self.actual and self.estado == "corriendo" and self.comp(i) is not None:
                d = self.ahora() - self.comp(i)
                prev, _ = self.anterior(i)
                oro = s["oro"]
                if d > 0 or (oro is not None and self.ahora() - prev > oro):
                    self.texto(p, 76, y, 70, 20, fmt_delta(d), 14,
                               C_ATRAS_PIERDE if d > 0 else C_ADELANTE_PIERDE, Qt.AlignRight)
            pasado = i < self.actual and self.estado != "parado"
            self.texto(p, 150, y, W - 158, 20, "-" if pasado else fmt(self.comp(i), 3),
                       14, C_TEXTO, Qt.AlignRight)

    def grafica(self, p, r):
        p.setPen(Qt.NoPen)
        p.setBrush(QColor(255, 255, 255, 8))
        p.drawRoundedRect(r, 6, 6)
        p.setBrush(Qt.NoBrush)
        mid = r.top() + r.height() / 2
        puntos = [(0.0, 0.0, None)]
        for i in range(len(self.segs)):
            d = self.delta(i)
            if d is not None:
                puntos.append((self.tiempos[i], d, i))
        if self.estado in ("corriendo", "pausa") and self.comp(self.actual) is not None:
            d = self.ahora() - self.comp(self.actual)
            if d > 0:
                puntos.append((self.ahora(), d, None))
        tmax = max([pt[0] for pt in puntos] + [1])
        dmax = max([abs(pt[1]) for pt in puntos] + [1000])
        if self.estado == "fin" or len(puntos) < 2:
            pass
        sx = lambda t: r.left() + 4 + (r.width() - 8) * t / tmax
        sy = lambda d: mid + (r.height() / 2 - 6) * d / dmax  # positivo = detrás → abajo
        p.setPen(QPen(C_LINEA, 1, Qt.DashLine))
        p.drawLine(QPointF(r.left(), mid), QPointF(r.right(), mid))
        if len(puntos) < 2:
            return
        for a, b in zip(puntos, puntos[1:]):
            path = QPainterPath(QPointF(sx(a[0]), mid))
            path.lineTo(sx(a[0]), sy(a[1]))
            path.lineTo(sx(b[0]), sy(b[1]))
            path.lineTo(sx(b[0]), mid)
            path.closeSubpath()
            c = QColor(C_ADELANTE_GANA if (a[1] + b[1]) <= 0 else C_ATRAS_PIERDE)
            c.setAlpha(120)
            p.fillPath(path, c)
        p.setPen(QPen(C_TEXTO, 1.6))
        for a, b in zip(puntos, puntos[1:]):
            p.drawLine(QPointF(sx(a[0]), sy(a[1])), QPointF(sx(b[0]), sy(b[1])))
        for t, d, i in puntos[1:]:
            if i is None:
                continue
            c = C_ORO if self.es_oro(i) else (C_ADELANTE_GANA if d <= 0 else C_ATRAS_PIERDE)
            p.setPen(Qt.NoPen)
            p.setBrush(c)
            p.drawEllipse(QPointF(sx(t), sy(d)), 2.6, 2.6)
        p.setBrush(Qt.NoBrush)

    # ---------- ratón y menú
    def mousePressEvent(self, ev):
        if ev.button() == Qt.LeftButton:
            h = self.windowHandle()
            if h and h.startSystemMove():
                return
            self._arrastre = ev.globalPosition().toPoint() - self.frameGeometry().topLeft()

    def mouseMoveEvent(self, ev):
        if self._arrastre is not None:
            self.move(ev.globalPosition().toPoint() - self._arrastre)

    def mouseReleaseEvent(self, _ev):
        self._arrastre = None

    def contextMenuEvent(self, ev):
        m = QMenu(self)
        t = self.cfg["teclas"]
        info = QAction(f"Split {t['split']} · Deshacer {t['deshacer']} · Saltar {t['saltar']}"
                       f" · Pausa {t['pausa']} · Reiniciar {t['reiniciar']}", m)
        info.setEnabled(False)
        m.addAction(info)
        intentos = QAction(f"{self.datos['juego']} — {self.datos['categoria']} "
                           f"· {self.datos['intentos']} intentos", m)
        intentos.setEnabled(False)
        m.addAction(intentos)
        m.addSeparator()
        modo = m.addMenu("Tiempo")
        for clave, txt in (("igt", "De la partida (IGT, como los speedruns)"), ("rta", "Real (RTA)")):
            a = modo.addAction(txt, lambda c=clave: self.cambiar_cfg("tiempo", c))
            a.setCheckable(True)
            a.setChecked(self.cfg["tiempo"] == clave)
            a.setEnabled(self.estado == "parado")
        a = modo.addAction("Empezar solo al crear personaje",
                           lambda: self.cambiar_cfg("inicio_automatico", not self.cfg["inicio_automatico"]))
        a.setCheckable(True)
        a.setChecked(self.cfg["inicio_automatico"])
        m.addAction("Editar splits…", self.editar_splits)
        m.addAction("Cambiar categoría…", self.editar_categoria)
        esc = m.addMenu("Tamaño")
        for v in (1.0, 1.25, 1.5, 1.75, 2.0, 2.5):
            a = esc.addAction(f"{int(v * 100)} %", lambda v=v: self.cambiar_escala(v))
            a.setCheckable(True)
            a.setChecked(abs(v - self.cfg["escala"]) < 0.01)
        esq = m.addMenu("Esquina")
        for clave, txt in (("arriba-derecha", "Arriba derecha"), ("arriba-izquierda", "Arriba izquierda"),
                           ("abajo-derecha", "Abajo derecha"), ("abajo-izquierda", "Abajo izquierda")):
            a = esq.addAction(txt, lambda c=clave: self.cambiar_esquina(c))
            a.setCheckable(True)
            a.setChecked(self.cfg["esquina"] == clave)
        esq.addSeparator()
        for sc in QApplication.screens():
            arriba = sc.geometry().top() == min(x.geometry().top() for x in QApplication.screens())
            a = esq.addAction(f"Pantalla {'de arriba' if arriba else 'de abajo'} ({sc.name()})",
                              lambda n=sc.name(): self.cambiar_pantalla(n))
            a.setCheckable(True)
            a.setChecked(sc.name() == self.cfg["pantalla"])
        filas = m.addMenu("Splits visibles")
        for v in (4, 6, 8, 10, 12, 16, 20):
            a = filas.addAction(str(v), lambda v=v: self.cambiar_filas(v))
            a.setCheckable(True)
            a.setChecked(v == self.cfg["filas_visibles"])
        m.addSeparator()
        m.addAction("Borrar PB y oros…", self.borrar_pb)
        m.addAction("Salir", QApplication.quit)
        m.exec(ev.globalPos())

    def cambiar_cfg(self, k, v):
        self.cfg[k] = v
        guardar(F_CONFIG, self.cfg)
        self.update()

    def cambiar_escala(self, v):
        self.cfg["escala"] = v
        guardar(F_CONFIG, self.cfg)
        self.aplicar_escala()

    def cambiar_filas(self, v):
        self.cfg["filas_visibles"] = v
        guardar(F_CONFIG, self.cfg)
        self.aplicar_escala()

    def editar_splits(self):
        if self.estado != "parado":
            QMessageBox.information(self, "Crono", "Reinicia la carrera antes de editar los splits.")
            return
        actual = "\n".join(s["nombre"] for s in self.segs)
        txt, ok = QInputDialog.getMultiLineText(
            self, "Editar splits", "Un split por línea (el último es el final):", actual)
        if not ok:
            return
        nombres = [n.strip() for n in txt.splitlines() if n.strip()]
        if not nombres:
            return
        if len(nombres) == len(self.segs):
            for s, n in zip(self.segs, nombres):
                s["nombre"] = n
        else:
            # Cambia el número de splits: el PB y los oros dejan de valer.
            if QMessageBox.question(self, "Crono", "Cambia el número de splits: se borrarán "
                                    "el PB y los mejores segmentos. ¿Seguir?") != QMessageBox.Yes:
                return
            self.datos["segmentos"] = [{"nombre": n, "pb": None, "oro": None} for n in nombres]
        guardar(F_SPLITS, self.datos)
        self.reiniciar_estado()
        self.aplicar_escala()

    def editar_categoria(self):
        txt, ok = QInputDialog.getText(self, "Categoría", "Categoría:",
                                       text=self.datos["categoria"])
        if ok and txt.strip():
            self.datos["categoria"] = txt.strip()
            guardar(F_SPLITS, self.datos)

    def borrar_pb(self):
        if QMessageBox.question(self, "Crono", "¿Borrar el PB y los mejores segmentos?") \
                == QMessageBox.Yes:
            for s in self.segs:
                s["pb"] = s["oro"] = s["ultima"] = None
            guardar(F_SPLITS, self.datos)
            self.reiniciar_estado()
            self.update()


def main():
    app = QApplication(sys.argv)
    app.setApplicationName("crono-elden")
    app.setDesktopFileName("crono-elden")
    w = Crono()
    if "--captura" in sys.argv:
        demo(w)
        img = w.grab()
        img.save(sys.argv[sys.argv.index("--captura") + 1])
        return
    w.show()
    sys.exit(app.exec())


def demo(w):
    """Estado de ejemplo para comprobar el dibujo sin jugar."""
    for s, pb, oro in zip(w.segs, (162000, 431000, 790000, 3840000),
                          (150000, 250000, 340000, 3000000)):
        s["pb"], s["oro"] = pb, oro
    w.estado = "corriendo"
    w.tiempos = [159600, 431000 + 18000] + [None] * (len(w.segs) - 2)
    w.actual = 2
    w.inicio = time.monotonic() - 611.64
    w.igt_run = 611640


if __name__ == "__main__":
    main()

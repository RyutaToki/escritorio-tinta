#!/usr/bin/env python3
"""Arreglar píxel atascado: hace parpadear rápido una zona pequeña de la pantalla.

1. Se abre a pantalla completa en el monitor de arriba, en negro (B cambia el fondo
   negro/blanco/gris para encontrar el píxel azul).
2. Clic derecho encima del píxel añade un cuadro (puede haber varios); clic izquierdo
   sobre un cuadro lo quita.
   Las flechas mueven el cuadro elegido 1 px (Mayús: 10 px), + / - cambian su tamaño,
   Tab elige el siguiente cuadro, Supr lo borra y C los borra todos.
3. Espacio empieza/para el parpadeo. Esc sale.
No mires fijamente el parpadeo (puede molestar o marear).
"""
import sys, time
from PySide6.QtCore import Qt, QTimer, QRect
from PySide6.QtGui import QPainter, QColor, QFont
from PySide6.QtWidgets import QApplication, QWidget

PANTALLA = sys.argv[1] if len(sys.argv) > 1 else "DP-2"
COLORES = [QColor(255, 0, 0), QColor(0, 255, 0), QColor(0, 0, 255),
           QColor(255, 255, 255), QColor(0, 0, 0)]
FONDOS = [QColor(0, 0, 0), QColor(255, 255, 255), QColor(128, 128, 128)]


class Pixel(QWidget):
    def __init__(self):
        super().__init__()
        self.setWindowTitle("Arreglar píxel")
        self.setCursor(Qt.CrossCursor)
        self.cuadros = []  # [QPoint centro, lado]
        self.sel = -1
        self.fondo = 0
        self.parpadeo = False
        self.inicio = 0
        self.i = 0
        self.t = QTimer(self)
        self.t.timeout.connect(self.paso)
        self.t.start(16)

    def paso(self):
        if self.parpadeo:
            self.i += 1
        self.update()

    def focusNextPrevChild(self, _siguiente):
        return False  # que Tab llegue a keyPressEvent en vez de mover el foco

    def mousePressEvent(self, ev):
        pt = ev.position().toPoint()
        if ev.button() == Qt.RightButton:  # clic derecho: añade un cuadro
            lado = self.cuadros[self.sel][1] if self.cuadros else 24
            self.cuadros.append([pt, lado])
            self.sel = len(self.cuadros) - 1
        elif ev.button() == Qt.LeftButton:  # clic izquierdo: quita el cuadro que haya debajo
            for n in range(len(self.cuadros) - 1, -1, -1):
                centro, lado = self.cuadros[n]
                r = QRect(0, 0, lado + 8, lado + 8)
                r.moveCenter(centro)
                if r.contains(pt):
                    self.cuadros.pop(n)
                    self.sel = len(self.cuadros) - 1
                    if not self.cuadros:
                        self.parpadeo = False
                    break
        self.update()

    def keyPressEvent(self, ev):
        k, paso = ev.key(), 10 if ev.modifiers() & Qt.ShiftModifier else 1
        if k == Qt.Key_Escape:
            QApplication.quit()
        elif k == Qt.Key_Space and self.cuadros:
            self.parpadeo = not self.parpadeo
            self.inicio = time.monotonic()
        elif k == Qt.Key_B:
            self.fondo = (self.fondo + 1) % len(FONDOS)
        elif k == Qt.Key_C:
            self.cuadros, self.sel, self.parpadeo = [], -1, False
        elif not self.cuadros:
            pass
        elif k == Qt.Key_Tab:
            self.sel = (self.sel + 1) % len(self.cuadros)
        elif k in (Qt.Key_Delete, Qt.Key_Backspace):
            self.cuadros.pop(self.sel)
            self.sel = len(self.cuadros) - 1
            if not self.cuadros:
                self.parpadeo = False
        elif k in (Qt.Key_Plus, Qt.Key_Equal):
            self.cuadros[self.sel][1] = min(200, self.cuadros[self.sel][1] + 4)
        elif k == Qt.Key_Minus:
            self.cuadros[self.sel][1] = max(4, self.cuadros[self.sel][1] - 4)
        else:
            d = {Qt.Key_Left: (-paso, 0), Qt.Key_Right: (paso, 0),
                 Qt.Key_Up: (0, -paso), Qt.Key_Down: (0, paso)}.get(k)
            if d:
                c = self.cuadros[self.sel][0]
                c.setX(c.x() + d[0])
                c.setY(c.y() + d[1])
        self.update()

    def paintEvent(self, _ev):
        p = QPainter(self)
        p.fillRect(self.rect(), QColor(0, 0, 0) if self.parpadeo else FONDOS[self.fondo])
        claro = self.fondo == 1 and not self.parpadeo
        for n, (centro, lado) in enumerate(self.cuadros):
            r = QRect(0, 0, lado, lado)
            r.moveCenter(centro)
            if self.parpadeo:
                p.fillRect(r, COLORES[(self.i + n) % len(COLORES)])
            else:
                p.setPen(QColor(226, 88, 44) if n == self.sel else QColor(120, 120, 120))
                p.drawRect(r.adjusted(-2, -2, 2, 2))
        p.setPen(QColor(40, 40, 40) if claro else QColor(150, 150, 150))
        p.setFont(QFont("Inter", 13))
        if self.parpadeo:
            m, s = divmod(int(time.monotonic() - self.inicio), 60)
            txt = f"Parpadeando {m:02d}:{s:02d} · deja 20-30 min · Espacio para · Esc sale"
        elif not self.cuadros:
            txt = "Clic derecho encima del píxel azul pone un cuadro · B cambia el fondo · Esc sale"
        else:
            c = self.cuadros[self.sel][0]
            txt = (f"{len(self.cuadros)} cuadro(s) · elegido en {c.x()},{c.y()} · clic der. añade · clic izq. quita"
                   " · Tab cambia · flechas mueven · + / - tamaño · Supr borra · C todos"
                   " · Espacio empieza · Esc sale")
        p.drawText(self.rect().adjusted(0, 0, 0, -30), Qt.AlignHCenter | Qt.AlignBottom, txt)


app = QApplication(sys.argv)
w = Pixel()
pant = next((s for s in app.screens() if s.name() == PANTALLA), app.primaryScreen())
w.setScreen(pant)
w.setGeometry(pant.geometry())
w.showFullScreen()
sys.exit(app.exec())

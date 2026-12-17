#!/usr/bin/env python3
"""Imágenes del arranque de Tinta (Plymouth): una gota de tinta naranja, la onda que abre al caer y el anillo del reloj
con sus 48 puntitos. Se dibujan a 1080 px de alto; el script las escala a la pantalla.
Uso: construir-arranque.py <carpeta de salida>"""
import math, sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

ACENTO = (226, 88, 44)
ACENTO_CLARO = (240, 138, 93)
CREMA = (243, 239, 233)
RADIO = round(0.31 * 1080)          # el mismo anillo que la pantalla de bloqueo
LADO = 2 * RADIO + 60
ONDAS = 24
SS = 4                               # supermuestreo para bordes suaves


def lienzo(w, h):
    return Image.new("RGBA", (w * SS, h * SS), (0, 0, 0, 0))


def bajar(im):
    return im.resize((im.width // SS, im.height // SS), Image.LANCZOS)


def con_brillo(im, color, radio, fuerza=1.0):
    """Añade un halo difuso del color debajo de lo dibujado."""
    alfa = im.getchannel("A").filter(ImageFilter.GaussianBlur(radio))
    halo = Image.new("RGBA", im.size, color + (0,))
    halo.putalpha(alfa.point(lambda a: min(255, int(a * fuerza))))
    return Image.alpha_composite(halo, im)


def gota():
    w, h = 44, 66
    im = lienzo(w, h); d = ImageDraw.Draw(im)
    r = 17 * SS; cx = w * SS / 2; cy = h * SS - r - 4 * SS
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=ACENTO + (255,))
    d.polygon([(cx, 4 * SS), (cx - r * 0.93, cy - r * 0.35), (cx + r * 0.93, cy - r * 0.35)], fill=ACENTO + (255,))
    d.ellipse([cx - r * 0.55, cy - r * 0.5, cx - r * 0.15, cy - r * 0.05], fill=ACENTO_CLARO + (200,))   # reflejo
    return con_brillo(bajar(im), ACENTO, 6, 0.8)


def onda(k):
    """Fotograma k de la onda: un aro que crece desde el centro hasta el radio del anillo y se va calmando."""
    f = (k + 1) / ONDAS
    r = RADIO * (1 - (1 - f) ** 3)                 # sale rápido y frena
    grosor = 10 * (1 - f) + 2
    alfa = int(255 * (1 - 0.65 * f))
    im = lienzo(LADO, LADO); d = ImageDraw.Draw(im)
    c = LADO * SS / 2
    d.ellipse([c - r * SS, c - r * SS, c + r * SS, c + r * SS], outline=ACENTO + (alfa,), width=int(grosor * SS))
    return con_brillo(bajar(im), ACENTO, 8, 0.7)


def anillo():
    """El anillo quieto: pista fina crema y las 12 marcas de las horas hacia dentro."""
    im = lienzo(LADO, LADO); d = ImageDraw.Draw(im)
    c = LADO * SS / 2
    d.ellipse([c - RADIO * SS, c - RADIO * SS, c + RADIO * SS, c + RADIO * SS], outline=CREMA + (70,), width=2 * SS)
    for i in range(12):
        a = -math.pi / 2 + i * math.pi / 6
        r1, r2 = (RADIO - 8) * SS, (RADIO - (30 if i % 3 == 0 else 20)) * SS
        d.line([(c + r1 * math.cos(a), c + r1 * math.sin(a)), (c + r2 * math.cos(a), c + r2 * math.sin(a))],
               fill=CREMA + (150,), width=(4 if i % 3 == 0 else 3) * SS)
    return bajar(im)


def punto(encendido):
    lado = 22
    im = lienzo(lado, lado); d = ImageDraw.Draw(im)
    c = lado * SS / 2; r = (3.2 if encendido else 2) * SS
    d.ellipse([c - r, c - r, c + r, c + r], fill=(ACENTO if encendido else CREMA) + (255 if encendido else 90,))
    im = bajar(im)
    return con_brillo(im, ACENTO, 4, 1.2) if encendido else im


def entrada():
    w, h = 320, 44
    im = lienzo(w, h); d = ImageDraw.Draw(im)
    d.rounded_rectangle([0, 0, w * SS - 1, h * SS - 1], radius=h * SS // 2, fill=(14, 13, 16, 200),
                        outline=CREMA + (60,), width=SS)
    return bajar(im)


def main(salida):
    s = Path(salida); s.mkdir(parents=True, exist_ok=True)
    gota().save(s / "gota.png")
    for k in range(ONDAS):
        onda(k).save(s / f"onda-{k:02d}.png")
    anillo().save(s / "anillo.png")
    punto(False).save(s / "punto.png")
    punto(True).save(s / "punto-on.png")
    entrada().save(s / "entrada.png")


if __name__ == "__main__":
    main(sys.argv[1])

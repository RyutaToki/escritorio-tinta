#!/usr/bin/env python3
# Pruebas del detector de bin/tinta-gesto (coordenadas normalizadas 0–1, sin touchpad real).
import importlib.machinery, importlib.util, unittest
from pathlib import Path

RUTA = str(Path(__file__).resolve().parent.parent / "bin" / "tinta-gesto")
_cargador = importlib.machinery.SourceFileLoader("tinta_gesto", RUTA)
_spec = importlib.util.spec_from_loader("tinta_gesto", _cargador)
gesto = importlib.util.module_from_spec(_spec); _cargador.exec_module(gesto)


def recorrido(d, desde, hasta, pasos=6, dur=0.3, y=0.5, dy=0.0, dedos=2, t0=0.0, sep=(0.0, 0.1)):
    """Mueve `dedos` dedos de x=desde a x=hasta y devuelve las acciones no nulas."""
    acciones = []
    for i in range(pasos + 1):
        f = i / pasos
        x = desde + (hasta - desde) * f
        pts = [(x - sep[0] * k, y + dy * f + sep[1] * k) for k in range(dedos)]
        a = d.toque(t0 + dur * f, pts)
        if a: acciones.append(a)
    d.toque(t0 + dur + 0.05, [])   # levantar
    return acciones


class Detector(unittest.TestCase):
    def test_abre_desde_borde(self):
        self.assertEqual(recorrido(gesto.Detector(), 0.97, 0.70), ["abrir"])

    def test_no_abre_desde_centro(self):
        self.assertNotIn("abrir", recorrido(gesto.Detector(), 0.60, 0.30))

    # Minimizadas (columna izquierda, modo desactivado con Windows+X): 2 dedos desde el borde izquierdo hacia
    # dentro la sacan; 2 dedos hacia la izquierda la esconden.
    def test_muestra_minimizadas_desde_borde_izquierdo(self):
        self.assertEqual(recorrido(gesto.Detector(), 0.03, 0.30), ["mostrar"])

    def test_muestra_con_dedos_uno_al_lado_del_otro(self):
        # el dedo de la izquierda en el borde, el otro ya fuera de la franja
        self.assertEqual(recorrido(gesto.Detector(), 0.20, 0.47, sep=(0.17, 0.0)), ["mostrar"])

    def test_esconde_minimizadas_hacia_izquierda(self):
        self.assertEqual(recorrido(gesto.Detector(), 0.60, 0.30), ["esconder"])

    def test_desde_centro_hacia_derecha_no_muestra(self):
        self.assertEqual(recorrido(gesto.Detector(), 0.40, 0.70), ["cerrar"])

    def test_no_abre_con_un_dedo(self):
        self.assertEqual(recorrido(gesto.Detector(), 0.97, 0.70, dedos=1), [])

    def test_no_abre_si_es_vertical(self):
        self.assertEqual(recorrido(gesto.Detector(), 0.97, 0.80, dy=0.4), [])

    def test_no_abre_si_es_lento(self):
        self.assertEqual(recorrido(gesto.Detector(), 0.97, 0.70, dur=1.5), [])

    def test_cierra_hacia_derecha(self):
        self.assertEqual(recorrido(gesto.Detector(), 0.40, 0.70), ["cerrar"])

    def test_dispara_una_vez(self):
        self.assertEqual(recorrido(gesto.Detector(), 0.97, 0.20, pasos=20), ["abrir"])

    def test_se_rearma_al_levantar(self):
        d = gesto.Detector()
        self.assertEqual(recorrido(d, 0.97, 0.70) + recorrido(d, 0.97, 0.70, t0=2), ["abrir", "abrir"])

    def test_abre_con_dedos_uno_al_lado_del_otro(self):
        # índice y corazón en horizontal: el de la izquierda empieza fuera de la franja del borde
        self.assertEqual(recorrido(gesto.Detector(), 0.97, 0.70, sep=(0.17, 0.0)), ["abrir"])

    def test_tercer_dedo_anula(self):
        self.assertEqual(recorrido(gesto.Detector(), 0.97, 0.70, dedos=3), [])


if __name__ == "__main__":
    unittest.main()

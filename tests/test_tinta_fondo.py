#!/usr/bin/env python3
# Pruebas de bin/tinta-fondo con un HOME temporal y systemctl / tinta-fondo-rotar falsos.
import json, os, subprocess, tempfile, unittest
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
AYUDANTE = RAIZ / "bin" / "tinta-fondo"

FALSO = """#!/bin/sh
printf '%s\\n' "$(basename "$0") $*" >> "$TINTA_REGISTRO"
[ "$(basename "$0")" = systemctl ] && [ "$2" = is-active ] && { echo inactive; exit 3; }
exit 0
"""


class TintaFondo(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        t = Path(self.tmp.name)
        self.carpeta = t / "Fondos de pantalla"; self.carpeta.mkdir()
        self.bin = t / "bin"; self.bin.mkdir()
        for nombre in ("systemctl", "tinta-fondo-rotar"):
            f = self.bin / nombre; f.write_text(FALSO); f.chmod(0o755)
        self.registro = t / "registro"; self.registro.write_text("")
        self.env = dict(os.environ, HOME=str(t), TINTA_FONDO_CARPETA=str(self.carpeta),
                        XDG_CONFIG_HOME=str(t / "config"), XDG_STATE_HOME=str(t / "state"),
                        TINTA_REGISTRO=str(self.registro), PATH=f"{self.bin}:{os.environ['PATH']}")

    def tearDown(self):
        self.tmp.cleanup()

    def correr(self, *args):
        r = subprocess.run([str(AYUDANTE), *args], env=self.env, capture_output=True, text=True)
        self.assertEqual(r.returncode, 0, r.stderr)
        return r.stdout

    def llamadas(self):
        return self.registro.read_text().splitlines()

    def test_estado_lista_ordenada(self):
        for n in ("b.png", "a.JPG", "notas.txt", "c d «e».webp"):
            (self.carpeta / n).write_text("x")
        d = json.loads(self.correr("estado"))
        self.assertEqual(d["fondos"], [str(self.carpeta / n) for n in ("a.JPG", "b.png", "c d «e».webp")])
        self.assertIs(d["auto"], False)

    def test_estado_carpeta_vacia(self):
        d = json.loads(self.correr("estado"))
        self.assertEqual(d["fondos"], [])
        self.assertEqual(d["minutos"], 60)

    def test_intervalo_redondea_y_limita(self):
        dropin = Path(self.env["XDG_CONFIG_HOME"]) / "systemd/user/tinta-fondo.timer.d/intervalo.conf"
        for pedido, esperado in ((75, 90), (5, 30), (5000, 1440)):
            self.correr("intervalo", str(pedido))
            self.assertIn(f"OnUnitActiveSec={esperado}min", dropin.read_text())
            self.assertEqual(json.loads(self.correr("estado"))["minutos"], esperado)

    def test_poner_apaga_auto(self):
        ruta = str(self.carpeta / "mi fondo 'raro'.jpg")
        self.correr("poner", ruta)
        ll = self.llamadas()
        self.assertIn(f"tinta-fondo-rotar {ruta}", ll)
        self.assertIn("systemctl --user disable --now tinta-fondo.timer tinta-fondo-momento.timer", ll)

    def test_auto_enciende_y_apaga_los_dos(self):
        self.correr("auto", "on")
        self.assertIn("systemctl --user enable --now tinta-fondo.timer tinta-fondo-momento.timer", self.llamadas())
        self.correr("auto", "off")
        self.assertIn("systemctl --user disable --now tinta-fondo.timer tinta-fondo-momento.timer", self.llamadas())

    def test_azar_no_toca_timer(self):
        self.correr("azar")
        ll = self.llamadas()
        self.assertIn("tinta-fondo-rotar ", ll)
        self.assertFalse([l for l in ll if "enable" in l or "disable" in l])


if __name__ == "__main__":
    unittest.main()

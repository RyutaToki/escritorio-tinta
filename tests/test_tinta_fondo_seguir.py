#!/usr/bin/env python3
# Pruebas de tema/fondo/tinta-fondo-seguir con qdbus6 y tinta-fondo-rotar falsos.
import os, subprocess, tempfile, unittest
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
SEGUIR = RAIZ / "tema" / "fondo" / "tinta-fondo-seguir"

QDBUS = """#!/bin/sh
cat "$TINTA_PLASMA"
"""
ROTAR = """#!/bin/sh
printf '%s\\n' "tinta-fondo-rotar $*" >> "$TINTA_REGISTRO"
"""


class TintaFondoSeguir(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        t = Path(self.tmp.name)
        self.bin = t / "bin"; self.bin.mkdir()
        for nombre, guion in (("qdbus6", QDBUS), ("tinta-fondo-rotar", ROTAR)):
            f = self.bin / nombre; f.write_text(guion); f.chmod(0o755)
        self.fondo = t / "Fondos de pantalla" / "mi fondo «nuevo».jpg"
        self.fondo.parent.mkdir(); self.fondo.write_text("x")
        self.estado = t / "state" / "tinta-fondo-actual"; self.estado.parent.mkdir()
        self.plasma = t / "plasma"; self.registro = t / "registro"; self.registro.write_text("")
        self.env = dict(os.environ, XDG_STATE_HOME=str(t / "state"), TINTA_PLASMA=str(self.plasma),
                        TINTA_REGISTRO=str(self.registro), PATH=f"{self.bin}:{os.environ['PATH']}")

    def tearDown(self):
        self.tmp.cleanup()

    def correr(self, plugin, url):
        self.plasma.write_text(f"{plugin}\n{url}\n")
        r = subprocess.run([str(SEGUIR)], env=self.env, capture_output=True, text=True)
        self.assertEqual(r.returncode, 0, r.stderr)
        return self.registro.read_text().splitlines()

    def test_fondo_cambiado_fuera_rehace_copias(self):
        self.estado.write_text("/otro/anterior.jpg")
        self.assertEqual(self.correr("org.kde.image", f"file://{self.fondo}"),
                         [f"tinta-fondo-rotar --sin-escritorio {self.fondo}"])

    def test_url_con_escapes(self):
        url = "file://" + str(self.fondo).replace(" ", "%20")
        self.assertEqual(self.correr("org.kde.image", url), [f"tinta-fondo-rotar --sin-escritorio {self.fondo}"])

    def test_mismo_fondo_no_hace_nada(self):
        self.estado.write_text(str(self.fondo))
        self.assertEqual(self.correr("org.kde.image", f"file://{self.fondo}"), [])

    def test_otro_tipo_de_fondo_o_archivo_que_no_existe(self):
        self.assertEqual(self.correr("org.kde.color", ""), [])
        self.assertEqual(self.correr("org.kde.image", "file:///no/existe.jpg"), [])


if __name__ == "__main__":
    unittest.main()

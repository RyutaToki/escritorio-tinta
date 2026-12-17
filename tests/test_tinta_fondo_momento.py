#!/usr/bin/env python3
# Pruebas de tema/fondo/tinta-fondo-momento: sol, coordenadas, grupos y elección (con HOME y carpeta temporales).
import datetime as dt, importlib.machinery, importlib.util, os, subprocess, tempfile, unittest
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
SCRIPT = RAIZ / "tema" / "fondo" / "tinta-fondo-momento"

DIA = "2026-12-21T12:00:00+01:00"
NOCHE = "2026-12-21T20:00:00+01:00"


def cargar():
    cargador = importlib.machinery.SourceFileLoader("tinta_fondo_momento", str(SCRIPT))
    spec = importlib.util.spec_from_loader("tinta_fondo_momento", cargador)
    m = importlib.util.module_from_spec(spec); cargador.exec_module(m)
    return m


class Momento(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        t = Path(self.tmp.name)
        self.config = t / "config"; self.config.mkdir()
        self.carpeta = t / "Fondos de pantalla"; self.carpeta.mkdir()
        self.viejo = os.environ.get("XDG_CONFIG_HOME")
        os.environ["XDG_CONFIG_HOME"] = str(self.config)
        self.m = cargar()
        self.m.zona = lambda: "Europe/Madrid"

    def tearDown(self):
        if self.viejo is None: os.environ.pop("XDG_CONFIG_HOME", None)
        else: os.environ["XDG_CONFIG_HOME"] = self.viejo
        self.tmp.cleanup()

    # ---- sol ----
    def cerca(self, real, h, mi):
        esperado = real.replace(hour=h, minute=mi, second=0, microsecond=0)
        self.assertLess(abs((real - esperado).total_seconds()), 5 * 60, f"{real} vs {esperado}")

    def test_sol_madrid_invierno(self):
        salida, puesta = self.m.sol(dt.date(2026, 12, 21), 40.4, -3.68)
        self.assertEqual(salida.utcoffset(), dt.timedelta(0))
        self.cerca(salida, 7, 33); self.cerca(puesta, 16, 51)

    def test_sol_madrid_verano(self):
        salida, puesta = self.m.sol(dt.date(2026, 6, 21), 40.4, -3.68)
        self.cerca(salida, 4, 44); self.cerca(puesta, 19, 48)

    def test_momento(self):
        f = dt.datetime.fromisoformat
        self.assertEqual(self.m.momento(f(DIA)), "dia")
        self.assertEqual(self.m.momento(f(NOCHE)), "noche")
        self.assertEqual(self.m.momento(f("2026-12-21T07:00:00+01:00")), "noche")

    # ---- coordenadas ----
    def test_conf_valida(self):
        (self.config / "tinta-fondo.conf").write_text("lat=43.36\nlon=-8.41\n")
        self.assertEqual(self.m.coordenadas(), (43.36, -8.41))

    def test_conf_invalida_usa_zona(self):
        (self.config / "tinta-fondo.conf").write_text("lat=abc\n")
        lat, lon = self.m.coordenadas()
        self.assertAlmostEqual(lat, 40.4, places=1); self.assertAlmostEqual(lon, -3.68, places=1)

    def test_zona_desconocida_usa_madrid(self):
        self.m.zona = lambda: "UTC"
        self.assertEqual(self.m.coordenadas(), (40.4, -3.68))

    # ---- grupos ----
    def test_grupo_mayusculas(self):
        self.assertEqual(self.m.grupo("/x/Claro-a.jpg"), "dia")
        self.assertEqual(self.m.grupo("/x/oscuro-a.jpg"), "noche")
        self.assertEqual(self.m.grupo("/x/jinx.png"), "noche")

    # ---- CLI ----
    def cli(self, ahora, *args):
        env = dict(os.environ, XDG_CONFIG_HOME=str(self.config), TINTA_FONDO_AHORA=ahora)
        (self.config / "tinta-fondo.conf").write_text("lat=40.4\nlon=-3.68\n")   # no depende de la zona del equipo
        return subprocess.run([str(SCRIPT), *args], env=env, capture_output=True, text=True)

    def fondos(self, *nombres):
        for n in nombres: (self.carpeta / n).write_bytes(b"x")

    def test_cli_momento(self):
        self.assertEqual(self.cli(DIA).stdout.strip(), "dia")
        self.assertEqual(self.cli(NOCHE).stdout.strip(), "noche")

    def test_elegir_respeta_grupo(self):
        self.fondos("claro-a.jpg", "claro-b.png", "oscuro-c.jpg", "d.webp", "notas.txt")
        for _ in range(20):
            r = self.cli(DIA, "elegir", str(self.carpeta))
            self.assertEqual(r.returncode, 0, r.stderr)
            self.assertTrue(Path(r.stdout.strip()).name.startswith("claro-"), r.stdout)
        vistos = {Path(self.cli(NOCHE, "elegir", str(self.carpeta)).stdout.strip()).name for _ in range(20)}
        self.assertTrue(vistos <= {"oscuro-c.jpg", "d.webp"}, vistos)

    def test_elegir_no_repite_actual(self):
        self.fondos("claro-a.jpg", "claro-b.jpg")
        actual = str(self.carpeta / "claro-a.jpg")
        for _ in range(10):
            self.assertEqual(self.cli(DIA, "elegir", str(self.carpeta), actual).stdout.strip(),
                             str(self.carpeta / "claro-b.jpg"))

    def test_elegir_grupo_vacio_usa_todos(self):
        self.fondos("claro-a.jpg")
        self.assertEqual(self.cli(NOCHE, "elegir", str(self.carpeta)).stdout.strip(), str(self.carpeta / "claro-a.jpg"))

    def test_elegir_carpeta_vacia(self):
        r = self.cli(DIA, "elegir", str(self.carpeta))
        self.assertEqual(r.returncode, 1); self.assertTrue(r.stderr)

    def test_toca(self):
        self.assertEqual(self.cli(DIA, "toca", "/x/oscuro-c.jpg").returncode, 0)
        self.assertEqual(self.cli(DIA, "toca", "/x/claro-a.jpg").returncode, 1)
        self.assertEqual(self.cli(NOCHE, "toca", "/x/jinx.png").returncode, 1)

    def test_toca_no_si_el_grupo_falta(self):
        self.fondos("oscuro-c.jpg", "d.webp")   # de día no hay ningún claro: cambiar no arreglaría nada
        self.assertEqual(self.cli(DIA, "toca", str(self.carpeta / "d.webp"), str(self.carpeta)).returncode, 1)
        self.fondos("claro-a.jpg")
        self.assertEqual(self.cli(DIA, "toca", str(self.carpeta / "d.webp"), str(self.carpeta)).returncode, 0)

    def test_toca_sin_actual(self):
        self.assertEqual(self.cli(DIA, "toca").returncode, 0)
        self.assertEqual(self.cli(DIA, "toca", "").returncode, 0)


if __name__ == "__main__":
    unittest.main()

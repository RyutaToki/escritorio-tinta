#!/usr/bin/env python3
# Pruebas de bin/tinta-sistema con un /sys falso (TINTA_SYS) y /proc/cpuinfo falso (TINTA_CPUINFO).
import json, os, subprocess, tempfile, unittest
from pathlib import Path

AYUDANTE = Path(__file__).resolve().parent.parent / "bin" / "tinta-sistema"


class TintaSistema(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.sys = Path(self.tmp.name) / "sys"; (self.sys / "class/power_supply").mkdir(parents=True)
        self.cpuinfo = Path(self.tmp.name) / "cpuinfo"
        self.cpuinfo.write_text("processor\t: 0\nmodel name\t: AMD Ryzen 7 5700U with Radeon Graphics\n")
        self.env = dict(os.environ, TINTA_SYS=str(self.sys), TINTA_CPUINFO=str(self.cpuinfo))

    def tearDown(self):
        self.tmp.cleanup()

    def bateria(self, **campos):
        d = self.sys / "class/power_supply/BAT1"; d.mkdir()
        (d / "type").write_text("Battery\n")
        for k, v in campos.items():
            (d / k).write_text(f"{v}\n")

    def correr(self):
        r = subprocess.run([str(AYUDANTE)], env=self.env, capture_output=True, text=True)
        self.assertEqual(r.returncode, 0, r.stderr)
        return json.loads(r.stdout)

    def test_modelo_cpu_sin_coletilla(self):
        self.assertEqual(self.correr()["cpu"], "AMD Ryzen 7 5700U")

    def test_sin_bateria(self):
        self.assertEqual(self.correr()["bateria"], {"hay": False})

    def test_bateria_descargando_con_tiempo(self):
        self.bateria(capacity=78, status="Discharging", energy_now=30000000, power_now=10000000)
        self.assertEqual(self.correr()["bateria"], {"hay": True, "porcentaje": 78, "estado": "descargando", "minutos": 180})

    def test_bateria_cargando_tiempo_hasta_llena(self):
        self.bateria(capacity=50, status="Charging", energy_now=20000000, energy_full=40000000, power_now=20000000)
        self.assertEqual(self.correr()["bateria"], {"hay": True, "porcentaje": 50, "estado": "cargando", "minutos": 60})

    def test_bateria_sin_consumo_no_da_tiempo(self):
        self.bateria(capacity=100, status="Full", energy_now=40000000, power_now=0)
        self.assertEqual(self.correr()["bateria"], {"hay": True, "porcentaje": 100, "estado": "llena", "minutos": None})

    def test_claves_de_red_y_proceso(self):
        d = self.correr()
        self.assertEqual(set(d["red"]), {"tipo", "nombre", "senal"})
        self.assertEqual(set(d["proceso"]), {"nombre", "kb"})


if __name__ == "__main__":
    unittest.main()

#!/usr/bin/env python3
# Pruebas de bin/tinta-tiempo con un HOME temporal y un servidor HTTP falso (TINTA_TIEMPO_URL).
import http.server, importlib.machinery, importlib.util, json, os, subprocess, tempfile, threading, time, unittest
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
SCRIPT = RAIZ / "bin" / "tinta-tiempo"


def cargar():
    cargador = importlib.machinery.SourceFileLoader("tinta_tiempo", str(SCRIPT))
    spec = importlib.util.spec_from_loader("tinta_tiempo", cargador)
    m = importlib.util.module_from_spec(spec); cargador.exec_module(m)
    return m


class Falso(http.server.BaseHTTPRequestHandler):
    respuesta = b"{}"; estado = 200; pedidos = []
    def do_GET(self):
        Falso.pedidos.append(self.path)
        self.send_response(Falso.estado); self.end_headers(); self.wfile.write(Falso.respuesta)
    def log_message(self, *a): pass


def actual(temp, codigo, dia):
    return json.dumps({"current": {"temperature_2m": temp, "weather_code": codigo, "is_day": dia}}).encode()


class Tiempo(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.srv = http.server.HTTPServer(("127.0.0.1", 0), Falso)
        threading.Thread(target=cls.srv.serve_forever, daemon=True).start()

    @classmethod
    def tearDownClass(cls):
        cls.srv.shutdown()

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory(); t = Path(self.tmp.name)
        (t / "config").mkdir()
        (t / "config" / "tinta-fondo.conf").write_text("lat=40.4168\nlon=-3.7038\n")
        self.cache = t / "cache"
        self.env = dict(os.environ, HOME=str(t), XDG_CONFIG_HOME=str(t / "config"), XDG_CACHE_HOME=str(self.cache),
                        TINTA_TIEMPO_URL=f"http://127.0.0.1:{self.srv.server_port}/v1/forecast")
        Falso.pedidos = []; Falso.estado = 200; Falso.respuesta = actual(11.6, 3, 1)

    def tearDown(self):
        self.tmp.cleanup()

    def correr(self, env=None):
        r = subprocess.run([str(SCRIPT)], env=env or self.env, capture_output=True, text=True, timeout=20)
        self.assertEqual(r.returncode, 0, r.stderr)
        return json.loads(r.stdout)

    def test_codigos(self):
        m = cargar()
        self.assertEqual(m.traducir(0, True), ("weather-clear", "Despejado"))
        self.assertEqual(m.traducir(0, False), ("weather-clear-night", "Despejado"))
        self.assertEqual(m.traducir(2, True)[0], "weather-few-clouds")
        self.assertEqual(m.traducir(3, False)[0], "weather-overcast")
        self.assertEqual(m.traducir(45, True)[0], "weather-fog")
        self.assertEqual(m.traducir(61, True)[0], "weather-showers")
        self.assertEqual(m.traducir(80, True)[0], "weather-showers-scattered")
        self.assertEqual(m.traducir(66, True)[0], "weather-freezing-rain")
        self.assertEqual(m.traducir(73, True)[0], "weather-snow")
        self.assertEqual(m.traducir(95, True)[0], "weather-storm")
        self.assertEqual(m.traducir(999, True)[0], "weather-clouds")   # código desconocido: algo neutro

    def test_pide_y_traduce(self):
        d = self.correr()
        self.assertEqual(d, {"temp": 12, "icono": "weather-overcast", "texto": "Nublado"})
        self.assertEqual(len(Falso.pedidos), 1)
        p = Falso.pedidos[0]
        self.assertIn("latitude=40.42", p); self.assertIn("longitude=-3.7", p)   # coordenadas redondeadas
        self.assertNotIn("40.4168", p)

    def test_cache_no_vuelve_a_pedir(self):
        self.correr(); self.correr()
        self.assertEqual(len(Falso.pedidos), 1)

    def test_sin_red_usa_cache_reciente(self):
        self.correr()
        env = dict(self.env, TINTA_TIEMPO_URL="http://127.0.0.1:9/nada")
        fichero = self.cache / "tinta-tiempo.json"
        viejo = json.loads(fichero.read_text()); viejo["cuando"] -= 3600   # hace una hora: ya toca pedir
        fichero.write_text(json.dumps(viejo))
        self.assertEqual(self.correr(env)["temp"], 12)

    def test_sin_red_y_cache_vieja_nada(self):
        self.correr()
        fichero = self.cache / "tinta-tiempo.json"
        viejo = json.loads(fichero.read_text()); viejo["cuando"] -= 4 * 3600
        fichero.write_text(json.dumps(viejo))
        self.assertEqual(self.correr(dict(self.env, TINTA_TIEMPO_URL="http://127.0.0.1:9/nada")), {})

    def test_respuesta_rota(self):
        Falso.respuesta = b"esto no es json"
        self.assertEqual(self.correr(), {})
        Falso.respuesta = b'{"current": {}}'
        self.assertEqual(self.correr(), {})
        Falso.estado = 500; Falso.respuesta = actual(5, 0, 1)
        self.assertEqual(self.correr(), {})


if __name__ == "__main__":
    unittest.main()

# Fondos según el día y la noche — plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** que el fondo rotativo elija fondos `claro-` de día y el resto de noche, con el cambio a la salida/puesta del sol.

**Architecture:** un script Python nuevo, `tema/fondo/tinta-fondo-momento`, concentra la lógica (sol, grupo, elección);
`tinta-fondo-rotar` (bash) solo le pregunta qué fondo poner. Un temporizador nuevo de 10 min llama a
`tinta-fondo-rotar --si-toca`. `bin/tinta-fondo auto on|off` enciende/apaga los dos temporizadores.

**Tech Stack:** Python 3 (solo biblioteca estándar), bash, systemd de usuario, unittest.

**Spec:** `docs/superpowers/specs/2026-12-17-fondo-dia-noche-design.md`

## Global Constraints
- Sin red: el sol se calcula en local; nada sale del equipo.
- Coordenadas: `~/.config/tinta-fondo.conf` (`lat=40.4`, `lon=-3.68`, decimales, oeste negativo) si existe y es válido;
  si no, las de la zona horaria (`timedatectl show -p Timezone --value`, o el destino de `/etc/localtime`) en
  `/usr/share/zoneinfo/zone1970.tab` (formato ISO 6709 ±DDMM±DDDMM o ±DDMMSS±DDDMMSS); si nada sirve, Madrid (40.4, -3.68).
- Grupo de día: nombre de archivo que empieza por `claro-` (sin distinguir mayúsculas). Grupo de noche: todo lo demás.
- Extensiones válidas: `.jpg .jpeg .png .webp` (como ya hace `tinta-fondo-rotar`).
- Grupo vacío → se elige entre todos. Se evita repetir el actual si hay otro candidato.
- Variables para tests: `TINTA_FONDO_AHORA` (ISO 8601 con zona, p. ej. `2026-12-21T12:00:00+01:00`) sustituye a la hora real.
- Textos, comentarios y nombres en español, como el resto del repo.
- Commits: solo con permiso del usuario (pedirlo antes de cada uno).

## Review Focus
- Archivo de conf con basura (`lat=abc`, falta `lon`) → se ignora y se usan las de la zona; no revienta. (Tarea 1: `test_conf_invalida_usa_zona`)
- Zona sin entrada en zone1970.tab (p. ej. `UTC`) → Madrid. (Tarea 1: `test_zona_desconocida_usa_madrid`)
- Carpeta solo con fondos de un grupo → de noche sin oscuros elige un claro en vez de fallar. (Tarea 1: `test_elegir_grupo_vacio_usa_todos`)
- Fondo actual borrado o fuera de la carpeta con `--si-toca` → se trata por su nombre igualmente; si no hay actual, toca cambiar. (Tarea 1: `test_toca_sin_actual`)
- Mayúsculas en el prefijo (`Claro-…`) → cuenta como claro. (Tarea 1: `test_grupo_mayusculas`)

---

### Task 1: `tinta-fondo-momento`

**Files:**
- Create: `tema/fondo/tinta-fondo-momento` (ejecutable, `#!/usr/bin/env python3`)
- Test: `tests/test_tinta_fondo_momento.py`

**Interfaces:**
- Produces (CLI, lo usa la Tarea 2):
  - `tinta-fondo-momento` → imprime `dia` o `noche`.
  - `tinta-fondo-momento elegir <carpeta> [<actual>]` → imprime la ruta elegida al azar del grupo del momento; código 1 y mensaje a stderr si la carpeta no tiene fondos.
  - `tinta-fondo-momento toca [<actual>]` → código 0 si hay que cambiar (actual vacío o de otro grupo), 1 si no.
- Produces (Python, para los tests; el test carga el script con `importlib.machinery.SourceFileLoader`):
  - `sol(fecha: datetime.date, lat: float, lon: float) -> tuple[datetime, datetime]` — salida y puesta en UTC (aware).
  - `coordenadas() -> tuple[float, float]`
  - `momento(ahora: datetime) -> str` — `"dia"` si salida <= ahora < puesta del día local de `ahora`.
  - `grupo(ruta: str) -> str` — `"dia"` si el nombre empieza por `claro-`, si no `"noche"`.

- [ ] **Step 1: Write the failing tests** (`HOME`/`XDG_CONFIG_HOME` temporales; la zona se fuerza escribiendo la conf o, para los tests de zona, con una función `zona()` que el test sustituye en el módulo)

```python
def test_sol_madrid_invierno(self):      # 2026-12-21: salida ≈ 07:33 UTC, puesta ≈ 16:51 UTC (±5 min)
def test_sol_madrid_verano(self):        # 2026-06-21: salida ≈ 04:44 UTC, puesta ≈ 19:48 UTC (±5 min)
def test_momento(self):                  # Madrid: 2026-12-21T12:00+01:00 → "dia"; T20:00+01:00 → "noche"; T07:00+01:00 → "noche"
def test_conf_valida(self):              # conf lat=43.36 lon=-8.41 → coordenadas() == (43.36, -8.41)
def test_conf_invalida_usa_zona(self):   # conf "lat=abc" y zona Europe/Madrid → (≈40.40, ≈-3.68)
def test_zona_desconocida_usa_madrid(self):  # sin conf, zona "UTC" → (40.4, -3.68)
def test_grupo_mayusculas(self):         # grupo("/x/Claro-a.jpg") == "dia"; grupo("/x/oscuro-a.jpg") == grupo("/x/jinx.png") == "noche"
def test_elegir_respeta_grupo(self):     # carpeta {claro-a,claro-b,oscuro-c,d}; TINTA_FONDO_AHORA de día; 20 veces CLI elegir → siempre claro-*
def test_elegir_no_repite_actual(self):  # {claro-a,claro-b} de día con actual claro-a → siempre claro-b
def test_elegir_grupo_vacio_usa_todos(self):  # solo {claro-a} de noche → claro-a
def test_elegir_carpeta_vacia(self):     # código 1
def test_toca(self):                     # de día: toca oscuro-c → 0; toca claro-a → 1
def test_toca_sin_actual(self):          # toca sin argumento o "" → 0
```

- [ ] **Step 2:** `python3 -m unittest tests/test_tinta_fondo_momento.py -v` → falla (no existe el script).
- [ ] **Step 3: Implementar.** Sol: algoritmo NOAA (declinación y ecuación del tiempo por día juliano, ángulo horario con cenit 90,833°).
  `ahora` real = `datetime.now().astimezone()`, o `TINTA_FONDO_AHORA` con `datetime.fromisoformat`. El día que se mira
  es la fecha local de `ahora`. Aleatoriedad con `random.choice`.
- [ ] **Step 4:** `python3 -m unittest tests/test_tinta_fondo_momento.py -v` → todo OK.
- [ ] **Step 5: Commit** (con permiso): `git add tema/fondo/tinta-fondo-momento tests/test_tinta_fondo_momento.py`

### Task 2: rotación por grupos, comprobación cada 10 min e instalación

**Files:**
- Modify: `tema/fondo/tinta-fondo-rotar` (bloque de elección al azar, líneas 15-24, y opción nueva)
- Create: `tema/fondo/tinta-fondo-momento.service`, `tema/fondo/tinta-fondo-momento.timer`
- Modify: `tema/fondo/instalar-fondo.sh`
- Modify: `bin/tinta-fondo` (función `auto`)
- Test: `tests/test_tinta_fondo.py`

**Interfaces:**
- Consumes: CLI de la Tarea 1 (en el PATH tras instalar, `~/.local/bin/tinta-fondo-momento`).
- Produces: `tinta-fondo-rotar --si-toca` (sale sin hacer nada si `tinta-fondo-momento toca "$ACTUAL"` devuelve 1).

- [ ] **Step 1: Test que falla** en `tests/test_tinta_fondo.py`:
  `test_auto_enciende_y_apaga_los_dos` — `auto on` registra `systemctl --user enable --now tinta-fondo.timer tinta-fondo-momento.timer`; `auto off`, `disable --now` con los mismos dos.
  (El campo `auto` de `estado` sigue mirando solo `tinta-fondo.timer`.)
- [ ] **Step 2:** `python3 -m unittest tests/test_tinta_fondo.py -v` → falla ese test.
- [ ] **Step 3:** `auto(encender)` pasa los dos timers en la misma llamada a `systemctl`.
- [ ] **Step 4:** el mismo comando → todo OK.
- [ ] **Step 5:** `tinta-fondo-rotar`: sin argumento, `NUEVO=$(tinta-fondo-momento elegir "$CARPETA" "$ACTUAL")` en lugar del bucle
  (si falla, el mensaje de siempre y `exit 1`). `--si-toca`: lee `ACTUAL`; si `tinta-fondo-momento toca "$ACTUAL"` sale con 1, `exit 0`; si no, sigue como sin argumento.
- [ ] **Step 6:** unidades: `tinta-fondo-momento.service` (oneshot, `After=plasma-plasmashell.service`,
  `ExecStart=%h/.local/bin/tinta-fondo-rotar --si-toca`) y `tinta-fondo-momento.timer` (`OnBootSec=1min`,
  `OnUnitActiveSec=10min`, `AccuracySec=30s`, `WantedBy=timers.target`). `instalar-fondo.sh`: instala
  `tinta-fondo-momento` junto a los otros dos scripts, copia las dos unidades nuevas y las habilita con `enable --now`
  solo si `tinta-fondo.timer` está activo (respeta el fondo fijo).
- [ ] **Step 7: Verificar en vivo:** `bash -n tema/fondo/tinta-fondo-rotar`; ejecutar `tema/fondo/instalar-fondo.sh`;
  `tinta-fondo-momento` imprime lo esperado para la hora actual; `systemctl --user list-timers tinta-fondo-momento.timer`
  lo muestra; `tinta-fondo-rotar` pone un fondo del grupo del momento (mirar `~/.local/state/tinta-fondo-actual`);
  poner a mano uno del otro grupo con `tinta-fondo-rotar <archivo>` y luego `tinta-fondo-rotar --si-toca` lo cambia;
  repetir `--si-toca` no cambia nada. Toda la batería: `python3 -m unittest tests/test_tinta_*.py`.
- [ ] **Step 8: Commit** (con permiso).

### Task 3: README

**Files:**
- Modify: `README.md:41-46` (párrafo «Fondo rotativo»)

- [ ] **Step 1:** añadir que de día (entre salida y puesta de sol, calculadas en local con las coordenadas de la zona
  horaria o las de `~/.config/tinta-fondo.conf`) salen los `claro-` y de noche el resto, que cada 10 min
  `tinta-fondo-momento.timer` corrige el fondo si no toca, y que con el fondo fijo no se toca nada.
- [ ] **Step 2: Commit** (con permiso).

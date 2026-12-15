# Panel de avisos con gesto — plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** panel de notificaciones (forma B) en un widget nuevo que se abre con 2 dedos desde el borde derecho del touchpad.

**Architecture:** `org.tinta.avisos` (plasmoide al estilo de Cima con ventana flotante y atajo Meta+N) + `bin/tinta-gesto` (Python/evdev) que detecta el gesto e invoca el atajo por DBus de kglobalaccel.

**Tech Stack:** QML Plasma 6, Python 3 + python-evdev, systemd de usuario, udev.

**Spec:** `docs/superpowers/specs/2026-12-14-panel-avisos-design.md`

## Global Constraints
- Sin commits: el usuario da permiso para cada commit (los pasos «commit» se sustituyen por avisarle).
- Estilo: `_comun/Tema.js` y `Cristal.qml`; tinte del cristal como Cima `Qt.rgba(14/255,13/255,16/255,0.78)`.
- El repo debe instalarse solo con clonar + `aplicar-tinta.sh`.
- El touchpad no se captura (sin `grab()`).

## Review Focus
- Un dedo desde el borde derecho, o dos dedos en mitad del touchpad → no abre nada.
- Desplazamiento vertical con 2 dedos en el borde derecho → no abre (debe dominar el movimiento horizontal).
- Se reconecta si el touchpad desaparece (suspensión) — el servicio se reinicia (`Restart=always`).
- Notificación con HTML en el cuerpo → se ve el texto limpio.
- Sin touchpad (sobremesa) → `aplicar-tinta.sh` no instala el servicio y no falla.

---

### Task 1: Detector del gesto y servicio

**Files:** Create `bin/tinta-gesto`, `tema/gesto/70-tinta-touchpad.rules`, `tema/gesto/tinta-gesto.service`; Test `tests/test_tinta_gesto.py`

**Interfaces — Produces:** clase `Detector(borde=0.92, recorrido=0.15, tiempo=0.6)` con `toque(t: float, dedos: list[tuple[float,float]]) -> str|None` (coords normalizadas 0–1, `dedos` = dedos apoyados ahora) que devuelve `"abrir"` (2 dedos empiezan con x ≥ borde y bajan su x media ≥ recorrido, |dx| > 2·|dy|, en ≤ tiempo s), `"cerrar"` (2 dedos, x media sube ≥ recorrido con el mismo criterio, desde cualquier sitio) o `None`; dispara una sola vez por gesto, se rearma al levantar los dedos.

- [ ] Tests: `test_abre_desde_borde`, `test_no_abre_desde_centro`, `test_no_abre_con_un_dedo`, `test_no_abre_si_es_vertical`, `test_no_abre_si_es_lento`, `test_cierra_hacia_derecha`, `test_dispara_una_vez`. Cargar el script con `importlib.machinery.SourceFileLoader` como hacen los tests existentes.
- [ ] Correr `python3 -m unittest tests/test_tinta_gesto.py` → falla.
- [ ] Implementar `Detector` y el bucle: buscar el dispositivo con «Touchpad» en el nombre, leer slots MT (`ABS_MT_SLOT`, `ABS_MT_TRACKING_ID`, `ABS_MT_POSITION_X/Y`), en `SYN_REPORT` llamar a `toque`; acción → `gdbus call --session -d org.kde.kglobalaccel -o /component/plasmashell -m org.kde.kglobalaccel.Component.invokeShortcut "activate widget <id>"` (comprobar el nombre real del atajo con `shortcutNames`). Para cerrar con el gesto inverso usar la misma acción solo si el panel está abierto: el widget escribe su estado en `~/.local/state/tinta-avisos/abierto` (existe = abierto).
- [ ] Tests pasan. Regla udev: `KERNEL=="event*", SUBSYSTEM=="input", ENV{ID_INPUT_TOUCHPAD}=="1", TAG+="uaccess"`. Servicio: `ExecStart=%h/.local/bin/tinta-gesto`, `Restart=always`, `RestartSec=2`, `WantedBy=graphical-session.target`.

### Task 2: Widget org.tinta.avisos

**Files:** Create `plasmoides/org.tinta.avisos/metadata.json`, `contents/ui/main.qml`, `contents/ui/Aviso.qml`

**Interfaces — Consumes:** `Cristal`, `Icono` (`cerrar`), `Tema.js` de `_comun`. **Produces:** atajo global del applet Meta+N; fichero de estado `~/.local/state/tinta-avisos/abierto`.

- [ ] metadata copiado del de Cima (id `org.tinta.avisos`, nombre «Avisos»).
- [ ] `main.qml`: patrón de Cima (compact 1×1, `onExpandedChanged` → alternar), `PlasmaCore.Dialog` flotante, ancho 380, x = derecha − 380 − 14, y = 14, alto = pantalla − 28; contenido entra con `x` animado 250 ms OutCubic desde fuera; Esc / pierde foco → cerrar. Cabecera «NOTIFICACIONES» + «Limpiar todo»; `ListView` de `NotificationManager.Notifications` (mismas propiedades que Cima); vacío → «Sin notificaciones». Escribe/borra el fichero de estado con `touch`/`rm` vía DataSource executable.
- [ ] `Aviso.qml`: tarjeta (baldosa con icono, app en negrita, resumen·cuerpo sin HTML, hace cuánto a partir de `model.created`, ✕ que cierra).
- [ ] Verificar: `./instalar-plasmoides.sh`, añadir el widget al escritorio (como Cima en `disposicion.js`/`aplicar-tinta.sh`), asignar Meta+N, `notify-send prueba hola`, abrir con Meta+N y capturar pantalla.

### Task 3: Quitar notificaciones de Cima

**Files:** Modify `plasmoides/org.tinta.cima/contents/ui/Pestana.qml`, `Inicio.qml`, `main.qml` (modelo e import si queda sin uso), `tests/cima.test.mjs` si comprueba algo de eso.

- [ ] Quitar campana + número de la pestaña, la tarjeta Notificaciones de Inicio (calendario a todo el ancho) y `notificaciones`/`notis` de main.qml.
- [ ] `node --test tests/*.mjs` pasa; reinstalar y capturar Cima (pestaña e Inicio).

### Task 4: Instalación y documentación

**Files:** Modify `aplicar-tinta.sh`, `README.md`

- [ ] `aplicar-tinta.sh`: si hay touchpad (`grep -qi touchpad /proc/bus/input/devices`): instalar `python-evdev` con pacman si falta, copiar regla udev a `/etc/udev/rules.d/` + `udevadm control --reload && udevadm trigger`, copiar `bin/tinta-gesto` a `~/.local/bin`, servicio a `~/.config/systemd/user`, `enable --now`. Añadir el widget avisos y su atajo Meta+N igual que Cima.
- [ ] README: sección breve del panel de avisos y el gesto.
- [ ] Verificación real: servicio activo, gesto en el touchpad abre y cierra el panel (pedir al usuario que lo pruebe).

# Panel superior «Cima» — plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** un plasmoide `org.tinta.cima` que, desde una zona invisible arriba en el centro, enseña una pestaña con hora/fecha/CPU/RAM/notificaciones y, al hacer clic, un panel con pestañas Inicio, Multimedia y Rendimiento.

**Architecture:** panel de Plasma superior, transparente y centrado, que aloja el widget. El widget abre una ventana
flotante propia (`PlasmaCore.Dialog`, como la isla antigua — ver `git show 1ab63b2:plasmoides/org.tinta.isla/contents/ui/main.qml`)
donde se dibujan la pestaña y el panel. La lógica pura (intervalos, calendario, notas) vive en un `.js` probado con
Node; los fondos los gestiona un ayudante `bin/tinta-fondo` en Python probado con `unittest`.

**Tech Stack:** QML de Plasma 6 (`org.kde.plasma.plasmoid`, `plasma5support`, `org.kde.ksysguard.sensors`,
`org.kde.plasma.private.mpris`, `org.kde.notificationmanager`), Python 3 (sin dependencias), Node 26 (`node --test`).

**Spec:** `docs/superpowers/specs/2026-12-14-panel-superior-design.md`

## Global Constraints

- Estilo solo desde `plasmoides/_comun/Tema.js` (cristal, borde, texto `#f3efe9`, suave `#b9b1a8`, acento `#e2582c`, acentoClaro `#f08a5d`, gpu `#8fb3e8`, fuentes Inter / Space Grotesk).
- Ningún emoji en la interfaz: iconos SVG de trazo fino crema en `plasmoides/_comun/iconos/`.
- Intervalo del fondo: pasos de 30 min, mínimo 30, máximo 1440. Sin texto explicativo bajo el interruptor.
- Elegir un fondo a mano = fondo fijo (cambio automático apagado). «Al azar» no toca el interruptor.
- Carpeta de fondos: `~/Imágenes/Fondos de pantalla`. Notas: `~/.local/share/escritorio-tinta/notas.json` vía `tinta-notas`.
- Zona de activación ≤ 4 px de alto; nada aparece con una ventana a pantalla completa; se oculta con la marca `/run/user/$UID/tinta-apagando`.
- Respetar `T.portatil` (sondeos ≥ 3 s en portátil, 1,5 s en sobremesa).
- Textos en español. Atajo global Meta+C.
- El usuario pide confirmación antes de cada commit o push: los pasos «Commit» se hacen solo cuando lo autorice.

## Review Focus

1. Ventana maximizada (Firefox, x=189) con el ratón en y=0–40 del centro: los clics a la barra de pestañas deben llegar a Firefox salvo en la franja de ≤ 4 px.
2. Vídeo a pantalla completa y ratón arriba del todo: no debe salir la pestaña (se prueba en la Tarea 3).
3. Carpeta de fondos vacía o con nombres con espacios/acentos/comillas: la lista no se rompe y `poner` funciona (tests de la Tarea 1).
4. Sin reproductor MPRIS, sin notificaciones o sin batería (sobremesa): estados vacíos, sin «NaN» ni «undefined» en pantalla (Tareas 5–7).
5. Apagar con el panel abierto: el apagado no se bloquea (la ventana se oculta con la marca; prueba con `tinta-despedida --ensayo`, Tarea 3).

---

### Task 1: Ayudante `tinta-fondo`

**Files:**
- Create: `bin/tinta-fondo` (Python, ejecutable)
- Create: `tests/test_tinta_fondo.py`
- Modify: `aplicar-tinta.sh:9` (añadir `tinta-fondo` a la lista que se instala en `~/.local/bin`)

**Interfaces:**
- Produces (CLI; toda salida en JSON de una línea salvo error):
  - `tinta-fondo estado` → `{"actual": "<ruta>", "fondos": ["<ruta>", ...], "auto": true|false, "minutos": 60}` (fondos ordenados por nombre; extensiones jpg/jpeg/png/webp, sin distinguir mayúsculas).
  - `tinta-fondo poner <ruta>` → ejecuta `tinta-fondo-rotar <ruta>` y luego lo mismo que `auto off`.
  - `tinta-fondo azar` → ejecuta `tinta-fondo-rotar` (sin argumentos).
  - `tinta-fondo auto on|off` → `systemctl --user enable --now` / `disable --now tinta-fondo.timer`.
  - `tinta-fondo intervalo <min>` → redondea al múltiplo de 30 más cercano, lo limita a [30, 1440], escribe `~/.config/systemd/user/tinta-fondo.timer.d/intervalo.conf` con `[Timer]\nOnActiveSec=\nOnActiveSec=<min>min\nOnUnitActiveSec=\nOnUnitActiveSec=<min>min`, hace `daemon-reload` y, si el timer está activo, `restart`.
  - `auto` se lee con `systemctl --user is-active tinta-fondo.timer`; `minutos` del drop-in (60 si no existe). `actual` de `~/.local/state/tinta-fondo-actual`.
- Para los tests, variables de entorno: `TINTA_FONDO_CARPETA`, `XDG_CONFIG_HOME`, `XDG_STATE_HOME`, y `PATH` con `systemctl` y `tinta-fondo-rotar` falsos que registran sus argumentos en un archivo.

- [ ] **Step 1: Write the failing tests** (`unittest`, cada test con un `HOME` temporal y binarios falsos en `PATH`)
  - `test_estado_lista_ordenada`: carpeta con `b.png`, `a.JPG`, `notas.txt`, `c d «e».webp` → `fondos` = rutas de `a.JPG`, `b.png`, `c d «e».webp` en ese orden.
  - `test_estado_carpeta_vacia`: → `fondos == []`, sin excepción.
  - `test_intervalo_redondea_y_limita`: `intervalo 75` → drop-in con `OnUnitActiveSec=90min`; `intervalo 5` → `30min`; `intervalo 5000` → `1440min`; `estado` devuelve `minutos` 90/30/1440.
  - `test_poner_apaga_auto`: `poner "<ruta con espacios>"` → el falso `tinta-fondo-rotar` recibe exactamente esa ruta y el falso `systemctl` recibe `--user disable --now tinta-fondo.timer`.
  - `test_azar_no_toca_timer`: `azar` → `tinta-fondo-rotar` sin argumentos y `systemctl` sin llamadas de enable/disable.
- [ ] **Step 2: Run** `python3 -m unittest tests/test_tinta_fondo.py -v` → falla (no existe `bin/tinta-fondo`).
- [ ] **Step 3: Implement** `bin/tinta-fondo` con `subprocess.run([...])` (lista de argumentos, nunca shell).
- [ ] **Step 4: Run** el mismo comando → 5 tests OK.
- [ ] **Step 5: Commit** (con permiso) `bin/tinta-fondo tests/test_tinta_fondo.py aplicar-tinta.sh`.

### Task 2: Lógica pura `Cima.js`

**Files:**
- Create: `plasmoides/org.tinta.cima/contents/ui/Cima.js` (`.pragma library`, sin APIs de Qt)
- Create: `tests/cima.test.mjs` (carga el `.js` con `fs.readFileSync` + `new Function`, quitando la línea `.pragma`)

**Interfaces:**
- Produces:
  - `textoIntervalo(min) -> string`: 30 → `"cada 30 min"`, 60 → `"cada 1 h"`, 90 → `"cada 1 h 30 min"`, 1440 → `"cada 24 h"`.
  - `pasoIntervalo(min, signo) -> number`: ±30 limitado a [30, 1440].
  - `semanasMes(anio, mes0) -> [[{dia, mes0, anio, fuera}] x 7]`: semanas que empiezan en lunes, con días del mes anterior/siguiente marcados `fuera: true`; siempre 6 filas.
  - `claveDia(anio, mes0, dia) -> "YYYY-MM-DD"` (mismo formato que usa hoy la columna: comprobar en `plasmoides/org.tinta.columna/contents/ui/main.qml` y copiarlo).
  - `conNota(notas, clave, texto) -> notas'` y `sinNota(notas, clave, indice) -> notas'`: sin mutar la entrada; claves vacías se eliminan.
  - `fechaCorta(Date) -> "lun 14 dic"`, `fechaLarga(Date) -> "lunes 14 dic"` (nombres en español fijos en el código, no dependientes del locale).
  - `bytesLegibles(n) -> "2,4 MB/s"`-style (coma decimal; B, KB, MB, GB).
- [ ] **Step 1: Write the failing tests** con `node:test` y `assert`: los ejemplos de arriba, más `semanasMes(2026, 11)[0][0]` = `{dia: 30, mes0: 10, fuera: true}` (diciembre 2026 empieza en martes), `semanasMes(2026,1).length === 6`, y que `conNota` no muta.
- [ ] **Step 2: Run** `node --test tests/` → falla.
- [ ] **Step 3: Implement** las funciones.
- [ ] **Step 4: Run** `node --test tests/` → todo OK.
- [ ] **Step 5: Commit** (con permiso).

### Task 3: Esqueleto del widget: zona, pestaña, panel, pantalla completa y apagado

**Files:**
- Create: `plasmoides/org.tinta.cima/metadata.json` (Id `org.tinta.cima`, Name «Tinta · Cima», misma estructura que `org.tinta.dock/metadata.json`)
- Create: `plasmoides/org.tinta.cima/contents/ui/main.qml`
- Create: `plasmoides/_comun/iconos/*.svg` (campana, azar, carpeta, escoba, papelera, anterior, siguiente, pausa, play, cerrar, izquierda, derecha, mas, menos — los trazados de la maqueta `integrada-v2.html`, `stroke="#f3efe9"`, `stroke-width=1.7`, viewBox 24)
- Create: `plasmoides/_comun/Icono.qml` (`Image` de un svg de `iconos/` con `sourceSize` y opción de recolorear a `T.acento`); añadir a `_comun/qmldir`
- Modify: `tema/disposicion.js` (panel superior antes del dock: `location "top"`, `lengthMode "fit"`, `alignment "center"`, `hiding "windowsgobelow"`, `floating false`, `height` el mínimo que acepte Plasma; `addWidget("org.tinta.cima")` con `globalShortcut = "Meta+C"`)
- Modify: `aplicar-tinta.sh` (que ese panel no pinte marco: mismo tratamiento `panelOpacity 1` que se quitó para la isla, ahora buscando `plugin=org.tinta.cima`)

**Interfaces:**
- Produces en `main.qml` (las tareas 4–7 rellenan estos huecos):
  - `property string estado: "reposo" | "pestana" | "abierto"`
  - `property string seccion: "inicio" | "multimedia" | "rendimiento"`
  - `Item` con ids `huecoPestana` (contenido de la pestaña) y `huecoInicio`, `huecoMultimedia`, `huecoRendimiento` (contenido de cada sección), donde las tareas siguientes colocan sus componentes `Pestana.qml`, `Inicio.qml`, `Multimedia.qml`, `Rendimiento.qml` en `contents/ui/`.
  - `function orden(cmd)` (motor `executable`, como en la isla) y `function abrir()`, `cerrar()`.

- [ ] **Step 1: Implement** la ventana flotante única (`PlasmaCore.Dialog`, `NoBackground`, siempre encima, sin marco) centrada arriba; en reposo mide 420×4 y es transparente (zona de activación); al entrar el ratón → `estado = "pestana"` y la ventana pasa a medir la pestaña; la pestaña baja con `Easing.OutBack`; al salir el ratón 600 ms → `reposo`; clic → `abierto` (700 px de ancho, cabecera hora · pestañas · fecha); `Esc` o perder el foco → `reposo`. La ventana cambia de tamaño una vez por transición y solo se anima el contenido.
- [ ] **Step 2: Implement** el bloqueo por pantalla completa: un script KWin no está disponible desde el plasmoide, así que se usa `org.kde.taskmanager` (`TasksModel` filtrado a la pantalla actual, rol `IsFullScreen` de la ventana activa); con pantalla completa la zona no reacciona y la ventana se oculta. Y la marca de apagado copiando `leerApagado()` de la isla.
- [ ] **Step 3: Install** con `./instalar-plasmoides.sh`, añade el panel con un `evaluateScript` que ejecute solo el bloque del panel superior de `disposicion.js`, y `systemctl --user restart plasma-plasmashell`.
- [ ] **Step 4: Verify** con capturas (`spectacle -b -n -f -o …`) y `raton ir X Y` / `raton clic X Y`:
  - ratón en (960, 2) → sale la pestaña; ratón a (960, 400) → desaparece en < 1 s;
  - clic en la pestaña → panel desplegado con las tres pestañas y la activa en naranja; clic fuera → se cierra;
  - Firefox maximizado: `raton clic` en una pestaña del navegador en y=20 del centro la selecciona;
  - YouTube a pantalla completa (tecla `f`) y ratón en (960, 2) → no sale nada;
  - `tinta-despedida --ensayo` con el panel abierto → la ventana se oculta.
- [ ] **Step 5: Commit** (con permiso).

### Task 4: Contenido de la pestaña

**Files:** Create `plasmoides/org.tinta.cima/contents/ui/Pestana.qml`; Modify `main.qml` (colocarla en `huecoPestana`).

**Interfaces:**
- Consumes: `Cima.fechaCorta`, `Icono`, sensores `cpu/all/usage` y `memory/physical/used` / `total`, y `notificaciones.count` de la Tarea 5 (exponer en `main.qml` un `NotificationManager.Notifications` compartido con id `notificaciones`, `showExpired: true`, `showDismissed: true`, solo notificaciones, sin trabajos).
- [ ] **Step 1: Implement** hora (Space Grotesk 18, cada 5 s), fecha corta, minibarras CPU/RAM (36×5 px, acento), campana + insignia con el número (oculta si 0).
- [ ] **Step 2: Verify** con captura: la hora coincide con `date +%H:%M`; con `notify-send prueba hola` el número sube en uno.
- [ ] **Step 3: Commit** (con permiso).

### Task 5: Sección Inicio (calendario con notas y notificaciones)

**Files:** Create `plasmoides/org.tinta.cima/contents/ui/Inicio.qml`.

**Interfaces:**
- Consumes: `Cima.semanasMes`, `Cima.claveDia`, `Cima.conNota`, `Cima.sinNota`; `tinta-notas` (leer: `tinta-notas`; guardar: `tinta-notas guardar '<encodeURIComponent(JSON)>'`, como hace la columna); `notificaciones` de `main.qml` (métodos `close(index)` y `clear(...)` — confirmar firma en `/usr/lib/qt6/qml/org/kde/notificationmanager/notificationmanager.qmltypes`).
- [ ] **Step 1: Implement** calendario (flechas de mes, hoy en acento, puntito en días con nota, día seleccionado con contorno; debajo, notas del día con ✕ y un campo «Añadir nota» que guarda con Intro).
- [ ] **Step 2: Implement** lista de notificaciones (icono de la app en baldosa naranja suave, nombre, texto en una línea, ✕), «Limpiar todo» y «Sin notificaciones».
- [ ] **Step 3: Verify:** añadir una nota en el panel → aparece en `notas.json` y en la columna; `notify-send` ×3 → salen las 3; ✕ quita una y la insignia de la pestaña baja; «Limpiar todo» deja «Sin notificaciones».
- [ ] **Step 4: Commit** (con permiso).

### Task 6: Sección Multimedia (sonando y fondos)

**Files:** Create `plasmoides/org.tinta.cima/contents/ui/Multimedia.qml`.

**Interfaces:**
- Consumes: `Mpris.Mpris2Model` (`currentPlayer`: `track`, `artist`, `identity`, `artUrl`, `position`, `length`, `PlayPause()`, `Next()`, `Previous()` — mirar la isla antigua y `PanelRendimiento`/columna para el uso ya probado); `tinta-fondo estado|poner|azar|auto|intervalo` (Tarea 1); `Cima.textoIntervalo`, `Cima.pasoIntervalo`; `dolphin "<carpeta>"` para Carpeta y «+».
- [ ] **Step 1: Implement** «Sonando»: portada 100 px (sin portada → baldosa con degradado de acento), título, artista, app, barra de progreso con tiempos (posición actualizada cada segundo solo si está sonando), anterior / pausa-play (círculo acento) / siguiente; sin reproductor → «No suena nada».
- [ ] **Step 2: Implement** «Fondo de pantalla»: miniaturas 16:9 en rejilla de 3 con desplazamiento vertical, la actual con borde acento, «+» al final; botones Carpeta y Al azar; interruptor + −/+ con `textoIntervalo`. Tras cada orden, volver a leer `tinta-fondo estado`.
- [ ] **Step 3: Verify:** con YouTube sonando se ven título y controles y pausa/play funciona; clic en una miniatura → cambia el fondo y el interruptor queda apagado (`systemctl --user is-active tinta-fondo.timer` → `inactive`); + dos veces desde 60 → «cada 2 h» y el drop-in dice `120min`; Carpeta abre Dolphin en la carpeta.
- [ ] **Step 4: Commit** (con permiso).

### Task 7: Sección Rendimiento

**Files:** Create `plasmoides/org.tinta.cima/contents/ui/Rendimiento.qml`; Create `plasmoides/_comun/Grafica.qml` (barras de historial reutilizables: `property var valores`, `property color tono`).

**Interfaces:**
- Consumes: sensores (IDs comprobados con `kstatsviewer --list`): `cpu/all/usage`, `cpu/all/averageTemperature`, `memory/physical/used|total`, `memory/swap/used`, `gpu/gpu0/usage` (si no existe, el `tinta-limpiar gpu` que ya usa `PanelRendimiento`), `gpu/gpu0/usedVram|totalVram`, `gpu/gpu0/temperature`, `network/all/download|upload`, `disk/all/usedPercent|used|total|read|write`, `power/battery_BAT1/chargePercentage` y estado de carga/tiempo con el motor `powermanagement` de `plasma5support`; modelo de CPU (`/proc/cpuinfo`), Wi-Fi y señal (`nmcli -t -f ACTIVE,SSID,SIGNAL dev wifi`), proceso con más RAM (`ps -eo comm,rss --sort=-rss | sed -n 2p`) con el motor `executable` cada 10 s; botones con `tinta-limpiar` igual que `PanelRendimiento.qml`; `Cima.bytesLegibles`.
- [ ] **Step 1: Implement** rejilla 3×2 (CPU, RAM, GPU, Red, Disco, Batería) como en la maqueta; la tarjeta de batería se sustituye por la de botones si no hay batería; valores ausentes → «—».
- [ ] **Step 2: Verify:** valores comparados con `kstatsviewer cpu/all/usage` y `nmcli`; con `TINTA_PORTATIL`/`Tema.js` en modo portátil, el intervalo de sensores es 3000 ms; ningún «NaN»/«undefined» en la captura.
- [ ] **Step 3: Commit** (con permiso).

### Task 8: Documentación y repaso final

**Files:** Modify `README.md` (sección del widget Cima, `tinta-fondo`, disposición con el panel de arriba), `REINSTALAR.md` si menciona rutas nuevas.
- [ ] **Step 1:** Repasar la lista de *Review Focus* entera con capturas y anotar el resultado.
- [ ] **Step 2:** `python3 -m unittest tests/test_tinta_fondo.py` y `node --test tests/` → todo OK; `/usr/lib/qt6/bin/qmllint` sobre los `.qml` nuevos sin errores (avisos de módulos de Plasma no resueltos se aceptan).
- [ ] **Step 3: Commit** (con permiso).

# Riel y Anillo · plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** sustituir el dock de abajo y Kickoff por un dock vertical a la izquierda (Riel) y un menú de inicio que sale del anillo del reloj (Anillo).

**Architecture:** el Riel es un panel de Plasma vertical (`location = "left"`, siempre visible, así reserva su hueco y
la zona de maximizar de KWin empieza detrás de él) con `org.tinta.anillo` (botón de inicio), `org.tinta.dock`
(ahora también en vertical) y la bandeja. `org.tinta.anillo` declara `org.kde.plasma.launchermenu` para recibir la
tecla Windows y abre una `Kicker.DashboardWindow` a pantalla completa donde dibuja el anillo y las apps, con los
modelos de Kicker (AppsModel, RunnerModel, KAStatsFavoritesModel). La geometría del arco es lógica pura en `Anillo.js`,
probada con Node como `Reloj.js`.

**Tech Stack:** QML (Plasma 6, Qt 6), `org.kde.plasma.private.kicker`, `org.kde.taskmanager`, scripts y efectos JS de KWin, `node --test`.

**Spec:** `docs/superpowers/specs/2026-12-15-riel-anillo-design.md` · Referencia visual y de comportamiento:
`.superpowers/brainstorm/35081-1797374437/content/anillo-simulacion.html`.

## Global Constraints

- Paleta y letra de `_comun/Tema.js` (acento `#e2582c`, texto `#f3efe9`, Inter / Inter Display); nada de colores nuevos.
- Medidas del anillo idénticas a `org.tinta.reloj/Esfera.qml`: `diametro = 0.8178·h`, `radioAnillo = 0.46·diametro`,
  centro `x = bordeDerecho − 0.0533·h`, `y = h/2` (h = alto de la pantalla).
- Valores de la simulación: apps a `radioAnillo·1.23` (500 px con h = 1080), separación 19°, la elegida a 180° (las 9),
  20 px más fuera y escala 1.18; opacidad 1 hasta 66°, 0.35 hasta 88°, invisibles más allá; escala `max(0.7, 1 − |d|/260)`;
  entrada escalonada 35 ms por puesto, transiciones de 500 ms OutCubic; velo `rgba(0,0,0,.72)` hacia la izquierda.
- Todo se instala con `aplicar-tinta.sh` / `instalar-plasmoides.sh`; textos en español; comentarios en español como el resto del repo.
- **Sin commits**: el usuario da permiso para cada commit; al acabar se le pregunta.
- Probar en vivo lo justo: el usuario usa el equipo a la vez.

## Review Focus

1. Pulsar Windows con el Anillo abierto → debe cerrarse (no reabrirse ni quedarse a medias).
2. Búsqueda sin resultados o con resultados que no son apps (archivos, calculadora, «apagar») → nombre «Nada»/resultado legible, Intro no rompe nada.
3. Muchas apps en una categoría (Todas ≈ 60) → el giro llega a la última sin saltos y la rueda del touchpad no gira 10 de golpe.
4. Ventanas maximizadas y columna de minimizadas con el Riel → maximizada empieza tras riel + 189 px; la animación de minimizar va al hueco real de la tarjeta.
5. Segundo monitor → el Riel se oculta solo y el Anillo se abre en la pantalla donde se pulsa.

---

### Task 1: Geometría del Anillo (lógica pura)

**Files:**
- Create: `plasmoides/org.tinta.anillo/contents/ui/Anillo.js` (`.pragma library`)
- Test: `tests/anillo.test.mjs` (mismo patrón que `tests/reloj.test.mjs`)

**Interfaces:**
- Produces:
  - `medidas(anchoPantalla, altoPantalla) -> {cx, cy, radio, radioApps}` (coordenadas relativas a la pantalla)
  - `puesto(k, giro, foco, m) -> {x, y, opacidad, escala, grados}` (m = resultado de `medidas`)
  - `mover(foco, n, paso) -> int` (limitado a `[0, n−1]`; n = 0 → 0)
  - `rodar(acumulado, delta) -> {acumulado, pasos}` (un paso cada 120 unidades de `angleDelta.y`; positivo = hacia abajo)
  - `ciclo(i, n, paso) -> int` (categorías, da la vuelta)

- [ ] **Step 1: tests** en `tests/anillo.test.mjs`:
  - `medidas(1920,1080)` → `cx ≈ 1862.4`, `cy = 540`, `radio ≈ 406.3`, `radioApps ≈ 500` (±1).
  - `puesto(0,0,0,m)` → `grados = 180`, `x ≈ cx − (radioApps+20)`, `y = cy`, `escala = 1.18`, `opacidad = 1`.
  - `puesto(1,0,0,m).grados = 199`; `puesto(4,0,0,m).opacidad = 0.35` (76°); `puesto(5,0,0,m).opacidad = 0` (95°); `puesto(-3,0,0,m).y < cy` (por encima).
  - `mover(0,10,-1) = 0`, `mover(9,10,1) = 9`, `mover(3,0,1) = 0`.
  - `rodar(0,-60)` → 0 pasos, acumulado −60; `rodar(-60,-60)` → 1 paso, acumulado 0; `rodar(0,240)` → −2 pasos.
  - `ciclo(0,6,-1) = 5`, `ciclo(5,6,1) = 0`.
- [ ] **Step 2:** `node --test tests/anillo.test.mjs` → FAIL (no existe).
- [ ] **Step 3:** implementar con los valores de Global Constraints.
- [ ] **Step 4:** `node --test tests/*.mjs` → PASS (también reloj y cima).

### Task 2: Dock en vertical

**Files:**
- Modify: `plasmoides/org.tinta.dock/contents/ui/main.qml` (Row → layout según `Plasmoid.formFactor`)

**Interfaces:**
- Produces: el mismo `org.tinta.dock` funciona en panel horizontal y vertical.

- [ ] **Step 1:** `readonly property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical`; `lado` sale del ancho si es vertical; `Grid { columns: vertical ? 1 : -1 }` (o `Flow`) en vez de `Row`; `Layout.*Height` = implícito y `Layout.fillWidth` cuando es vertical.
- [ ] **Step 2:** el punto de abierta/activa va al borde derecho de la celda (barrita vertical 4×10 cuando activa) si es vertical; la burbuja (`ToolTipArea.location`) ya sigue a `Plasmoid.location`.
- [ ] **Step 3:** comprobar en vivo con un panel izquierdo de prueba (Task 4) — estela, clic que minimiza, clic derecho, punto.

### Task 3: Plasmoide `org.tinta.anillo`

**Files:**
- Create: `plasmoides/org.tinta.anillo/metadata.json` (`KPlugin.Id: org.tinta.anillo`, `X-Plasma-Provides: ["org.kde.plasma.launchermenu"]`, `X-Plasma-API-Minimum-Version: "6.0"`)
- Create: `plasmoides/org.tinta.anillo/contents/ui/main.qml` — botón compacto (icono `start-here-kde-plasma` del tema Tinta) y la `Kicker.DashboardWindow` (`backgroundColor: "transparent"`, `visualParent` = botón).
- Create: `plasmoides/org.tinta.anillo/contents/ui/Escena.qml` — velo, anillo encendido, apps, centro.
- Create: `plasmoides/org.tinta.anillo/contents/ui/Centro.qml` — nombre, descripción, buscador, categorías, apagado.

**Interfaces:**
- Consumes: `Anillo.js` (Task 1).
- Produces: `Plasmoid.activated` / `expanded` abre y cierra; la ventana se titula `tinta-anillo` (para los scripts de KWin si hiciera falta).

- [ ] **Step 1: ventana y anillo.** `onExpandedChanged` → `ventana.toggle()` y `expanded = false` (como avisos). Esc (`keyEscapePressed`) y clic fuera de apps/centro cierran. Anillo dibujado con Shapes/Canvas con las medidas de `Anillo.medidas` del `screenGeometry` de la ventana: pista naranja con brillo, 12 marcas como el reloj (encendidas según la hora), punto que viaja a las 9. Velo: degradado radial desde el centro del anillo.
- [ ] **Step 2: apps.** Modelo «Todas» = `Kicker.AppsModel { flat: true; sorted: true; autoPopulate: true; appletInterface: root }`; categorías = `Kicker.AppsModel { flat: false }` (filas de nivel superior con `modelForRow`); «Fijadas» = `Kicker.KAStatsFavoritesModel` con `initForClient("org.tinta.anillo.favoritos")`; la primera vez (`Plasmoid.configuration.portado` = false) `portOldFavorites` con firefox, dolphin, tinta-claude, konsole, steam, tatakai, youtube-music, coachdex. Cada app: `Repeater` sobre el modelo activo con `Anillo.puesto`; icono `Kirigami.Icon { source: model.decoration }` en baldosa 76 px radio 22 (como la simulación); clic en la elegida = `modelo.trigger(fila, "", null)` + cerrar; clic en otra = elegirla.
- [ ] **Step 3: teclado y rueda.** ↑↓ `mover`; ←→ `ciclo` de categoría (Todas, Fijadas, luego las de KDE); `WheelHandler` con `Anillo.rodar`; Intro lanza; cualquier letra va al buscador (`keyEventProxy` = campo de búsqueda).
- [ ] **Step 4: búsqueda.** `Kicker.RunnerModel { mergeResults: true; appletInterface: root; runners: ["krunner_services", "krunner_systemsettings", "calculator", "krunner_sessions", "krunner_powerdevil", "baloosearch", "locations"] }`; con texto, el modelo activo pasa a `runner.modelForRow(0)`; sin resultados → nombre «Nada», descripción «Prueba con otra palabra», Intro no hace nada.
- [ ] **Step 5: apagado.** Cuatro botones (bloquear, suspender, reiniciar, apagar) con `Kicker.SystemModel` (`trigger` por `favoriteId`: `lock-screen`, `suspend`, `reboot`, `shutdown`).
- [ ] **Step 6:** `./instalar-plasmoides.sh`; añadirlo a un panel y probar en vivo: Windows abre, Windows/Esc cierran, Review Focus 1–3. Si Better Blur desenfoca la ventana entera, decidir con el usuario (aceptarlo o excluir la ventana).

### Task 4: Riel en la disposición

**Files:**
- Modify: `tema/disposicion.js` (bloque «Dock» y copia del segundo monitor)
- Modify: `aplicar-tinta.sh` (comentario/línea del botón de Kickoff → icono del Anillo si hace falta)

- [ ] **Step 1:** panel `location = "left"`, `lengthMode = "fit"`, `alignment = "center"`, `floating = true`, `hiding = "none"`, `height = 62` (grosor); widgets: `org.tinta.anillo`, `org.tinta.dock` (mismos launchers), `org.kde.plasma.marginsseparator`, bandeja (misma config). Sin Kickoff.
- [ ] **Step 2:** segundo monitor: igual a la izquierda con `hiding = "autohide"`.
- [ ] **Step 3:** aplicar solo la disposición en vivo (`qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$(cat tema/disposicion.js)"`) y comprobar con captura: no queda dock abajo, Riel a la izquierda, Windows abre el Anillo.

### Task 5: KWin con el Riel

**Files:**
- Modify: `tema/kwin/tinta-minimizar/contents/code/main.js:47` (zona = `effects.clientArea(KWin.MaximizeArea, pantalla, escritorio)` en vez de `screen.geometry`)
- Modify: `tema/kwin/tinta-minimizadas/contents/ui/main.qml:157` (asomar también si el ratón está sobre el borde de la pantalla `≤ pantalla.x + 1`, no solo en `area.x`)
- Comprobar sin cambios: `tema/kwin/tinta-maximizar` (usa `MaximizeArea`, ya empieza tras el panel).

- [ ] **Step 1:** cambios; recargar el efecto (`unloadEffect`/`loadEffect` por DBus) y el script (truco del Id único, ver memoria).
- [ ] **Step 2:** Review Focus 4: maximizar Konsole → x = ancho del riel + 189; minimizar → la animación acaba en la tarjeta.

### Task 6: Cierre

- [ ] **Step 1:** README: Riel y Anillo en lugar de dock y Kickoff; `org.tinta.anillo` en la lista de widgets.
- [ ] **Step 2:** `node --test tests/*.mjs` y `python3 -m unittest tests/test_tinta_*.py` → PASS.
- [ ] **Step 3:** preguntar al usuario si hacer commit / push.

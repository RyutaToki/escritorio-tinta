# Panel superior de Tinta («Cima») — diseño

Fecha: 2026-12-14 · Maqueta aprobada: `.superpowers/brainstorm/8194-1797213549/content/integrada-v2.html`

## Para qué

El usuario quiere un sistema de escritorio a su gusto, inspirado en el panel superior de Caelestia Shell, que sale de
la parte de arriba de la pantalla. Sustituirá a la columna derecha (`org.tinta.columna`), que se quitará cuando esto
esté terminado; mientras tanto conviven y los duplicados no importan. No tiene nada que ver con el dock de abajo ni
con la isla de Claude que se acaba de borrar (no lleva nada de Claude).

## Cómo se comporta

1. **Reposo:** no se ve nada. Hay una zona invisible arriba en el centro (unos 420 px de ancho).
2. **Pestaña:** al pasar el ratón por esa zona baja, con rebote, una pestaña de cristal pegada al borde superior,
   con esquinas redondeadas solo abajo: hora (Space Grotesk), fecha corta («lun 14 dic»), CPU y RAM como
   minibarras naranjas, y campana con el número de notificaciones (sin número si no hay). Si el ratón se va, se
   recoge a los ~600 ms.
3. **Panel desplegado:** clic en la pestaña → crece un panel de ~700 px de ancho, pegado arriba. Cabecera: hora a la
   izquierda, pestañas en el centro (Inicio · Multimedia · Rendimiento; la activa en naranja), fecha larga a la
   derecha. Se cierra con clic fuera o Esc. Se ve una sección cada vez.

### Inicio
- **Calendario del mes** con flechas para cambiar de mes; hoy en naranja; puntito en los días con nota. Clic en un
  día → debajo salen sus notas y se puede añadir o borrar una. Usa las mismas notas que la columna
  (`tinta-notas`, `~/.local/share/escritorio-tinta/notas.json`).
- **Notificaciones:** la lista de Plasma (icono de la app, nombre, texto), ✕ para quitar una, «Limpiar todo», y
  «Sin notificaciones» si está vacía. Las emergentes de Plasma siguen como están.

### Multimedia
- **Sonando** (MPRIS, el reproductor actual): portada grande, título, artista, app, barra de progreso con tiempos,
  anterior / pausa-play (botón principal en círculo naranja) / siguiente. Sin reproductor: mensaje tranquilo.
- **Fondo de pantalla:** miniaturas de `~/Imágenes/Fondos de pantalla` (la del fondo actual con borde naranja) y un
  hueco «+» final. Botones **Carpeta** (abre Dolphin en esa carpeta; el «+» hace lo mismo) y **Al azar** (pone otro al azar y no toca el interruptor; decisión del constructor). Clic en
  una miniatura → se pone con `tinta-fondo-rotar <archivo>` (escritorio, bloqueo e inicio de sesión) y **el cambio
  automático se apaga** (el fondo queda fijo).
- **Cambio automático:** interruptor + botones − / + que cambian el intervalo de 30 en 30 min (30 min – 24 h).
  Sin texto explicativo debajo. Controla `tinta-fondo.timer` (activar/parar y su intervalo).

### Rendimiento
Seis tarjetas en rejilla 3×2: **CPU** (uso con gráfica de historial, modelo, temperatura) · **RAM** (usada de total,
swap, proceso que más gasta) · **GPU** (uso con gráfica azul, VRAM, temperatura) · **Red** (nombre de la Wi-Fi o
«Cable», señal, bajada/subida) · **Disco** (ocupado de `/`, lectura/escritura) · **Batería** (porcentaje, cargando o
no, tiempo restante; en un sobremesa sin batería la tarjeta no aparece o muestra otra cosa) y los botones
**Liberar memoria** y **Borrar caché** que ya existen.

### Aspecto
Todo con `Tema.js` (cristal, borde, texto crema, acento `#e2582c`, Inter / Space Grotesk) y el cristal que vigila el
fondo actual, como los demás widgets. **Ningún emoji:** iconos SVG propios de trazo fino crema (campana, azar,
carpeta, escoba, papelera, anterior/siguiente/pausa/play, ✕, flechas, −/+), como los de la maqueta. Los iconos de las
notificaciones son los de cada app, sobre una baldosa naranja suave.

## Objetivos, no objetivos y lo que lo estropearía
- Objetivo: lo de arriba, con datos reales y el modo portátil de `Tema.js` (sondeos más espaciados).
- No objetivos: quitar la columna (será otro paso), nada de Claude, cambiar el dock.
- Lo estropearía: que la zona invisible tape clics de las ventanas maximizadas (la barra de pestañas de Firefox está
  en y≈8–36 en el centro) más allá de unos pocos píxeles; que aparezca o se pueda despertar con una ventana a
  pantalla completa; que bloquee el apagado (ventana flotante de plasmashell que KWin no cierra); parpadeos o
  tirones al abrir y cerrar.

## Enfoques
- **A. Widget de Plasma en un panel superior (elegido por el usuario).** Como la isla antigua: un panel
  transparente arriba, centrado, y el widget abre su propia ventana flotante (`PlasmaCore.Dialog`) para la
  pestaña y el panel. Reutiliza `_comun` (cristal, `PanelRendimiento`, `Polvo`, `Tema.js`), MPRIS, sensores de
  ksysguard y el modelo de notificaciones de Plasma.
- B. Script de KWin (como `tinta-minimizadas`): control total de la ventana, pero sin acceso fácil a notificaciones
  ni sensores y con recargas engorrosas. Descartado.
- C. Quickshell (lo que usa Caelestia): lo más flexible, pero es otro programa, rehace todos los datos y choca con
  las notificaciones de Plasma. Descartado.

## Decisiones técnicas (del constructor, revisables)
- Nuevo plasmoide `plasmoides/org.tinta.cima` (Tinta · Cima). Lo instala `instalar-plasmoides.sh` como los demás.
- `tema/disposicion.js` vuelve a crear un panel superior centrado, transparente, «las ventanas van debajo», con
  este widget; `aplicar-tinta.sh` le da el tratamiento de panel que no pinta marco (como tenía la isla).
- La zona de activación debe ser lo más fina posible (objetivo ≤ 4 px). Si Plasma no deja un panel tan fino, la
  zona será la propia ventana flotante transparente de 4 px y el panel solo la aloja.
- Pestaña y panel desplegado en una única ventana flotante (`PlasmaCore.Dialog`, sin fondo, siempre encima) que
  cambia de tamaño una sola vez por transición y anima solo su contenido, para evitar tirones (lección de la isla).
- Se oculta con la marca `/run/user/$UID/tinta-apagando` (como la isla) y no se despierta si hay una ventana a
  pantalla completa en la pantalla.
- Datos: reloj de QML; `org.kde.ksysguard.sensors` (CPU, temperatura, RAM, swap, GPU, red, disco);
  `org.kde.plasma.private.mpris`; `org.kde.notificationmanager` para la lista de notificaciones; batería por el
  motor `powermanagement`; nombre de la Wi-Fi y proceso que más RAM usa con órdenes cortas (`nmcli`, `ps`).
- Fondos: un ayudante `bin/tinta-fondo` (lista de fondos y fondo actual; `auto on|off`; `intervalo <min>` que
  escribe un *drop-in* de `tinta-fondo.timer` y lo reinicia; `poner <archivo>` = `tinta-fondo-rotar` + auto off).
- Atajo de teclado global para abrir/cerrar el panel: Meta+C (el que tenía la isla).
- Iconos SVG en `plasmoides/_comun/iconos/`.

## Lo que queda al constructor
Medidas finas, curvas de animación, cuántas miniaturas caben antes de desplazar, el texto exacto de los estados
vacíos y cómo se ve la tarjeta de batería en un equipo sin batería.

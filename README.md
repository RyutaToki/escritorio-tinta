# Escritorio Tinta

**Un escritorio KDE Plasma 6 de cristal líquido, tinta oscura y acento naranja.**

Tinta convierte Plasma en un escritorio coherente de arriba abajo: paneles y ventanas de cristal
esmerilado, widgets propios hechos en QML, un dock con indicadores animados, iconos y cursor a juego,
aplicaciones (Firefox, Thunderbird, Steam, Discord, Tatakai) retocadas con la misma paleta, RGB de los periféricos
sincronizado y hasta una despedida al apagar en la que el escritorio se deshace en polvo.
Convive con otro escritorio (ESTACIÓN) gracias a un selector que cambia entre los dos.

![Escritorio Tinta](capturas/escritorio.jpg)

<p align="center">
  <img src="capturas/dock-menu.jpg" width="49%" alt="Dock y menú de aplicaciones">
  <img src="capturas/cima.jpg" width="49%" alt="Cima, el panel superior">
</p>

![Konsole de cristal](capturas/konsole.jpg)

## Paleta

| | Color | Uso |
|---|---|---|
| ![](https://placehold.co/16x16/e2582c/e2582c.png) | `#e2582c` | acento: botones, selección, app activa, RGB |
| ![](https://placehold.co/16x16/f08a5d/f08a5d.png) | `#f08a5d` | acento claro |
| ![](https://placehold.co/16x16/141216/141216.png) | `#141216` | fondo de ventana |
| ![](https://placehold.co/16x16/0e0d10/0e0d10.png) | `#0e0d10` | tinta (lo más oscuro) |
| ![](https://placehold.co/16x16/f3efe9/f3efe9.png) | `#f3efe9` | texto crema |
| ![](https://placehold.co/16x16/b9b1a8/b9b1a8.png) | `#b9b1a8` | texto apagado |

## Qué incluye

### Plasma
- **Tema Plasma `tinta`** (`tema/construir-tema.py` → `tema/plasma-tinta/`): paneles, diálogos y tooltips de
  cristal con esquinas redondeadas, piezas estiradas sin costuras. El widget desplegado del dock (el menú de
  aplicaciones) se marca con la misma píldora naranja que la app activa, en vez de un resalte rectangular.
- **Kvantum `TintaGlass`** (`tema/construir-kvantum.py`): apps Qt translúcidas que Better Blur DX desenfoca.
- **Esquema de color** `tema/Tinta.colors`, **Konsole** (perfil, colores y pestañas de cristal) e
  **inicio de sesión** (`tema/inicio-sesion.sh`).
- **Iconos `Tinta`** (`tema/construir-iconos.py`): baldosas redondeadas en tinta con glifo crema.
- **Fondo rotativo** (`tema/fondo/`): cada hora un fondo al azar de `~/Imágenes/Fondos de pantalla`, el mismo a la vez
  en escritorio, pantalla de bloqueo e inicio de sesión (`tinta-fondo-rotar` + `tinta-fondo.timer`). Deja además una copia
  reducida en `~/.local/state/tinta-fondo/` que el cristal de los widgets vigila, así que se actualizan sin reiniciar
  Plasma. `tinta-fondo-rotar <archivo>` pone uno concreto; `tinta-fondo` (lo usa Cima) elige uno fijo, activa o para el
  cambio automático y cambia el intervalo de 30 en 30 min.
- **Disposición** (`tema/disposicion.js`): Cima arriba, avisos y reloj en el borde derecho, dock abajo y copia del dock oculta en el monitor de arriba.

### Widgets propios (`plasmoides/`)
- **Dock** (`org.tinta.dock`): lanzadores y ventanas agrupadas por app, punto crema para abierta, píldora
  naranja para activa y estela animada mientras arranca.
- **Cima** (`org.tinta.cima`): panel que baja desde el centro de arriba. En reposo no se ve (franja de 4 px); al pasar el
  ratón sale una pestaña con hora, fecha y CPU/RAM; al pulsarla (o con Meta+C), el panel con
  **Inicio** (calendario con las notas de Tinta), **Multimedia** (lo que suena y los fondos, con cambio
  automático) y **Rendimiento** (CPU, RAM, GPU, red, disco y batería). No aparece con una ventana a pantalla completa.
  El widget vive invisible en el escritorio de la pantalla principal y dibuja su propia ventana flotante.
- **Avisos** (`org.tinta.avisos`): panel de notificaciones, una tarjeta de cristal alta que entra por la derecha al
  arrastrar **dos dedos desde el borde derecho del touchpad** hacia la izquierda (o con Meta+N); el gesto contrario,
  Esc o pulsar fuera lo cierran. El gesto lo detecta `bin/tinta-gesto` (servicio de usuario `tinta-gesto`, lee el
  touchpad con python-evdev gracias a la regla udev `tema/gesto/70-tinta-touchpad.rules`); solo se instala si hay touchpad.
  Al abrirse, las ventanas que quedarían debajo se deslizan a la izquierda para dejarle hueco (lo hace `tinta-maximizar`)
  y la columna de minimizadas se esconde; al cerrarlo todo vuelve a su sitio. KWin lo sabe por el título de la ventana.
- **Reloj** (`org.tinta.reloj`): gran anillo que asoma por el borde derecho de la pantalla principal. Su mitad visible
  son 12 horas (sin AM/PM); las marcas de las horas pasadas se encienden en naranja y un punto luminoso marca el
  momento. Dentro, la hora (horas en contorno, minutos en naranja) y la fecha.
- **Rendimiento** (`org.tinta.rendimiento`): panel de rendimiento (CPU, RAM y GPU) como widget suelto (no se coloca por defecto).
- `_comun/`: piezas compartidas (cristal, barras, gráficas, iconos de trazo fino, punto que late, el panel de rendimiento y el **polvo** del apagado);
  `instalar-plasmoides.sh` las copia en cada widget y los instala.

### Cursor

![Cursor Bibata-Tinta](capturas/cursor.png)

- **`Bibata-Tinta`** (`tema/cursor/Bibata-Tinta`), el que se usa: Bibata Modern teñido de tinta con filo
  naranja. `aplicar-tinta.sh` lo instala y lo pone en Plasma, GTK y GNOME (`selector/tinta/al-entrar.sh`).
- **`Tinta-cursor`** (`tema/construir-cursor.py`): cursor propio generado desde SVG (tinta, filo crema, detalles
  naranja), instalado como alternativa.

### KWin
- **`tinta-desintegrar`**: las ventanas se deshacen en polvo al cerrarse (shader propio).
- **`tinta-minimizadas`** (script): las ventanas minimizadas aparecen a la izquierda como miniaturas en vivo
  giradas en perspectiva, al estilo del Organizador visual de macOS. Clic: vuelve al frente; clic central: cerrar.
  Flota sobre las ventanas; solo se aparta ante algo a pantalla completa (entonces asoma tocando el borde izquierdo).
  Si no caben todas, la columna se desplaza con la rueda.
- **`tinta-minimizar`** (efecto, sustituye a la lámpara mágica): al minimizar, la ventana se estrecha como una
  lámpara hacia el lateral, justo al hueco donde aparecerá su miniatura; al restaurar, sale de ese hueco.
  Copia la colocación de las tarjetas de `tinta-minimizadas`: si cambias medidas en uno, cámbialas en el otro.
- **`tinta-maximizar`** (script): maximizar deja la ventana en la zona a la derecha de la columna de minimizadas
  (x=189, todo el alto, como Firefox) en vez de a toda la pantalla. Sigue maximizada para KWin (botón de restaurar,
  restaurar devuelve su tamaño) y Rounded Corners le quita el redondeo para que encaje en las esquinas de la pantalla
  (necesita Rounded Corners del 12-12-2026 o posterior: tema/kwin/reconstruir-esquinas.sh). Margen: `IZQ` en main.js.
  También aparta las ventanas cuando se abre el panel de avisos (`AVISOS`, `DURACION` en main.js).
- **`tinta-apagado`**: el dock y el fondo se deshacen al apagar (lo carga la despedida, no se activa a mano).
- Better Blur DX forzado en todas las ventanas, Rounded Corners y decoración Breeze sin separadores.

### Despedida al apagar (`tema/apagado/`)
Al confirmar el apagado, el escritorio se despide por fases: las ventanas se cierran en polvo, luego los widgets,
después el dock, el fondo y el cursor, y la pantalla queda en negro.
- `cierre-al-apagar` (+ servicio): detecta el apagado confirmado, cierra Steam y las apps que lo bloqueaban y
  marca `/run/user/$UID/tinta-apagando` para que los widgets se deshagan.
- `tinta-despedida` (+ servicio): dirige la animación; retiene un bloqueo *delay* de logind para que se vea
  (`logind-tinta-despedida.conf` sube el límite a 15 s). Ensayo sin apagar: `tinta-despedida --ensayo`.
- `tinta-cursor-polvo`: capa transparente con una copia del cursor que también se deshace.
- `instalar-apagado.sh` lo instala todo.

### Aplicaciones a juego (`tema/apps/`)
- **Firefox**: ventana de cristal, páginas internas y YouTube en Tinta.
- **Thunderbird**: ventana de cristal, carpetas con píldora naranja y lista de mensajes en tarjetas.
- **Steam**: tema para Millennium (cliente, biblioteca y tienda).
- **Discord**: tema para Vesktop/Vencord con ventana translúcida (`aplicar-discord.sh`).
- **Tatakai**: ventana transparente, barra de desplazamiento y paleta.

### Programas propios (`programas/`)
- **Crono Elden**: cronómetro de speedrun estilo LiveSplit en cristal de Tinta, con IGT leído del juego y atajos F5–F10.
- **arreglar-pixel**: parpadeo rápido sobre un píxel atascado.
- **cambiar-audio**: F8 alterna altavoces ⇄ cascos.

Detalles en `programas/README.md`; se instalan con `programas/instalar-programas.sh`.

### Más
- `tema/rgb/`: ratón y teclado en `#e2582c` con OpenRGB al iniciar sesión; placa y gráfica apagadas.
- `bin/`: utilidades de los widgets (liberar memoria, limpiar caché de paquetes, notas, fondos y datos del sistema para Cima).
- `tests/`: `python3 -m unittest tests/test_tinta_*.py` y `node --test tests/*.mjs`.
- `selector/`: `cambiar-escritorio` y los hooks de entrada/salida de Tinta.
- `tema/kwin/reconstruir-esquinas.sh`: recompila Rounded Corners si el paquete no carga con el KWin instalado.

## Instalación

```bash
git clone https://github.com/RyutaToki/escritorio-tinta.git
cd escritorio-tinta
./instalar-plasmoides.sh
./aplicar-tinta.sh
```

`aplicar-tinta.sh` construye e instala el tema, iconos, cursor, Kvantum, efectos de KWin, Konsole, Discord,
RGB y el apagado, y aplica la disposición. Las rutas al fondo de pantalla (`~/Imágenes/Fondos/tinta-fondo.jpg`)
están en `aplicar-tinta.sh`, `tema/disposicion.js` y `plasmoides/_comun/Tema.js`.

`aplicar-tinta.sh` también instala el fondo rotativo. Los programas propios van aparte:
`programas/instalar-programas.sh`. Para montar todo en un sistema recién instalado, ver
[`REINSTALAR.md`](REINSTALAR.md).

**Requisitos:** Plasma 6, Kvantum, `kwin-effects-better-blur-dx`, `kwin-effect-rounded-corners` (o `-git`),
`rsvg-convert`, `xcursorgen`, `imagemagick` (fondo rotativo), PySide6 (cursor de la despedida y programas); opcionales: `openrgb` (RGB), Millennium (Steam,
`tema/apps/steam/instalar-millennium.sh`), Vesktop (Discord) y `squashfs-tools` (Tatakai).

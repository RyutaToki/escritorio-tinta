# Escritorio Tinta

Tema de escritorio KDE Plasma 6 de estilo *Liquid Glass*, intercambiable con ESTACIÓN (neon-grid) mediante el selector.

- `aplicar-tinta.sh` — construye e instala todo el tema y lo aplica.
- `selector/` — `cambiar-escritorio` y los hooks de entrada/salida de Tinta.
- `plasmoides/` — isla de Claude, dock, columna (calendario + Claude) y rendimiento; `instalar-plasmoides.sh` los instala.
- `tema/` — generadores del tema Plasma, Kvantum (TintaGlass), iconos, cursor, efecto KWin de desintegración, Konsole, Firefox y pantalla de inicio de sesión.
- `bin/` — utilidades que usan los widgets.
- `tema/tatakai/` — Tatakai a juego: ventana transparente, esquinas, barra de desplazamiento parcheada y paleta Tinta (ver su README).
- `tema/steam/` — Steam a juego con Millennium: tema Tinta para el cliente, la biblioteca y la tienda (ver su README).
- `tema/rgb/` — RGB de Tinta con OpenRGB al iniciar sesión: ratón y teclado en `#e2582c`, placa y gráfica apagadas (`tinta-rgb.sh` + servicio).
- `tema/kwin/reconstruir-esquinas.sh` — recompila Rounded Corners cuando el paquete no carga con el KWin instalado.

Requisitos: Plasma 6, Kvantum, kwin-effects-better-blur-dx, kwin-effect-rounded-corners (o `-git`), rsvg-convert, xcursorgen y, para Tatakai, squashfs-tools; para el RGB, openrgb; para Steam, Millennium (`tema/steam/instalar-millennium.sh`).

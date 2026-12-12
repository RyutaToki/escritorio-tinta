# Programas propios

Herramientas hechas a medida que acompañan al escritorio. `instalar-programas.sh` las instala todas;
cada carpeta tiene además su `instalar.sh`.

### Crono Elden (`crono-elden/`)
Cronómetro de speedrun al estilo LiveSplit con el aspecto de Tinta (ventana de cristal, acento naranja; verde,
rojo y oro conservan su significado de adelante, detrás y mejor segmento).
- Atajos globales leídos por evdev (funcionan con el juego en primer plano): **F5** iniciar/split, **F6** deshacer,
  **F7** saltar, **F9** pausa, **F10** reiniciar. F8 queda libre para `cambiar-audio`.
- Tiempo de partida (IGT) leído de la memoria de ELDEN RING por `igt/crono-igt` (C; mismos punteros que
  SoulSplitter). **Solo lee**, no escribe nada en el juego. Necesita `cap_sys_ptrace` (lo pone el instalador;
  recompilar la quita). También funciona en modo RTA (`"tiempo": "rta"` en `config.json`).
- Datos en `~/.local/share/crono-elden/`: `splits.json` (segmentos, PB, oros, última carrera) y `config.json`
  (escala, pantalla, esquina, teclas). Clic derecho en la ventana: editar splits, escala, esquina…
- Prueba sin jugar: `QT_QPA_PLATFORM=offscreen python3 crono.py --captura f.png`.
- Requisitos: `pyside6`, `gcc`; la regla udev `71-padctl-aux.rules` deja leer las teclas F del mando (padctl).

### arreglar-pixel (`arreglar-pixel/`)
Pantalla completa negra en el monitor indicado (`arreglar-pixel DP-2`) para localizar un píxel atascado y hacerlo
parpadear rápido en colores. Clic derecho añade un cuadro, flechas lo mueven, +/- cambian el tamaño, Espacio
empieza/para, B cambia el fondo, Esc sale. Requisito: `pyside6`.

### cambiar-audio (`cambiar-audio/`)
**F8** alterna la salida de sonido entre los altavoces (Creative Pebble V3) y los cascos (Logitech G733) y mueve
lo que esté sonando. Los nombres de las salidas están al principio del script (`pactl list sinks short`).
El atajo se registra por D-Bus en KGlobalAccel (en Plasma 6 escribir `kglobalshortcutsrc` no basta).

# Avisos de volumen y brillo en el anillo (diseño corto)

## Para qué
Que al subir o bajar el volumen o el brillo no salga la cajita gris de Plasma abajo en el centro, sino el arco del
reloj lateral llenándose en naranja, encima de las ventanas. El usuario delegó las decisiones («encárgate de todo»).

## Qué hace
- Plasma sigue decidiendo **cuándo** hay aviso (teclas de volumen, brillo, micro, brillo del teclado, distribución de
  teclado…), pero el **dibujo** es de Tinta: el anillo del borde derecho, a la misma escala y posición que
  `org.tinta.reloj`, por encima de todo y sin capturar clics.
- **Con valor** (volumen, brillo…): pista tenue de todo el semicírculo y arco naranja con brillo desde arriba (las 12)
  hasta el valor, con un punto crema en la punta; el arco se desliza al cambiar. Dentro del anillo, a media altura,
  una píldora oscura con el icono, el número grande en naranja (fuente del reloj) y debajo qué es («VOLUMEN»,
  «BRILLO»…). Si el máximo es mayor que 100 (sobreamplificación), el arco llega al final y el número dice el valor real.
  Silenciado: arco vacío y «SILENCIO».
- **Sin valor** (texto, p. ej. distribución de teclado o micro silenciado): solo la píldora con icono y texto.
- Aparece con un fundido corto; al acabar el tiempo de Plasma, desaparece.

## Cómo (enfoques)
- **Elegido: módulo QML propio para plasmashell.** Plasma 6.8 carga el aviso del módulo
  `org.kde.plasma.workspace.osd` (tipo `Osd`). Tinta instala uno con el mismo nombre en
  `~/.local/share/tinta/qml/` y un drop-in de systemd (`plasma-plasmashell.service.d/tinta-osd.conf`) pone esa carpeta
  en `QML_IMPORT_PATH` solo para plasmashell. Probado: plasmashell lo usa y le pasa `osdValue`, `osdMaxValue`, `icon`,
  `showingProgress`, `osdAdditionalText` y lee `timeout`. La pantalla de bloqueo (otro proceso) no se ve afectada.
- Descartado: paquete de aspecto con `osd/Osd.qml` (Plasma 6.8 ya no lo lee).
- Descartado: esconder el aviso de Plasma con un script de KWin y que el reloj mire volumen y brillo por su cuenta:
  el reloj saltaría también cuando la pantalla se atenúa sola por inactividad, y se perderían los avisos que Tinta no
  dibuja.

## Decisiones mías
- Ventana `PlasmaCore.Dialog` de tipo `Notification` (el tipo OSD lo centra KWin), `outputOnly`, sin fondo, título
  `tinta-osd`, pegada al borde derecho de la pantalla en que Plasma la abre, a todo su alto.
- Lógica pura en `Osd.js` (fracción, qué es por el icono, texto), probada con Node en `tests/osd.test.mjs`.
  Etiquetas por prefijo del icono: `audio-volume` → VOLUMEN, `microphone-sensitivity` → MICRÓFONO,
  `*brightness*` con `keyboard` → TECLADO, otro `*brightness*` → BRILLO; si no, sin etiqueta.
- Instalación: `tema/osd/instalar-osd.sh` (copia el módulo y `Tema.js`, crea el drop-in), llamado desde
  `aplicar-tinta.sh`; el README lo cuenta. Requiere reiniciar plasmashell (el instalador ya lo hace al final).
- Si un día plasmashell cambia lo que espera del módulo y falla, simplemente no hay aviso; para volver al de Plasma
  basta borrar el drop-in.

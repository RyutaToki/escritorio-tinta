# Panel de avisos (notificaciones) con gesto del touchpad — diseño

Fecha: 2026-12-14 · Estado: pendiente de aprobación

## Qué y por qué
El usuario quiere sacar las notificaciones de Cima (panel de arriba) y verlas en un panel propio
que aparece al **arrastrar dos dedos en el touchpad desde el borde derecho hacia la izquierda**.
El panel es rectangular y con el estilo de Tinta.

## Decidido por el usuario
- Forma: **B · tarjeta flotante alta** (maqueta en `.superpowers/brainstorm/…/notificaciones-diseno.html`):
  rectángulo separado del borde derecho, a casi toda la altura, esquinas `T.radio`, cristal de Tinta,
  cabecera «NOTIFICACIONES» + botón «Limpiar todo», lista de tarjetas (icono en baldosa naranja, app, texto, hace cuánto, ✕).
- Construcción: **widget nuevo + programa que vigila el gesto** (opción 1), no dentro de Cima.
- Gesto: **2 dedos** desde el borde derecho.

## Enfoques considerados
1. **Widget `org.tinta.avisos` + `bin/tinta-gesto`** (elegido): separación limpia, el panel funciona también por atajo, el gesto es intercambiable.
2. Panel dentro de Cima: menos código, pero Cima ya es compleja y pasaría a tener dos ventanas.
3. Panel que sigue al dedo: más vistoso, mucho más trabajo; posible mejora futura.

## Diseño
- **`plasmoides/org.tinta.avisos`**: mismo patrón que Cima (1×1 en el escritorio, `PlasmaCore.Dialog` flotante sin fondo,
  `Cristal` de `_comun`). Atajo global del applet **Meta+N** abre/cierra (truco `onExpandedChanged` de Cima).
  Entra deslizándose desde la derecha (~250 ms); se cierra con Esc, clic fuera (pierde foco), Meta+N o el gesto contrario
  (2 dedos de izquierda a derecha con el panel abierto — llamada de mi parte, se puede quitar).
  Modelo: `NotificationManager.Notifications` igual que Cima. Lista vacía → «Sin notificaciones».
  Ancho ~380 px, margen 14 px a derecha/arriba/abajo (por encima del dock no; el dock queda debajo, el panel encima).
- **`bin/tinta-gesto`** (Python + `python-evdev`): lee el touchpad (`ABS_MT_*`), y si **dos dedos** se apoyan
  con x en el **8 % derecho** y recorren hacia la izquierda ≥ 15 % del ancho en < 600 ms, invoca el atajo por DBus
  (`org.kde.kglobalaccel /component/plasmashell invokeShortcut`). Gesto inverso para cerrar. No captura el touchpad
  (sin `grab`), así que el desplazamiento normal sigue funcionando; puede desplazar un poco la ventana bajo el cursor (aceptado).
  Lógica de detección separada en una función pura con tests (`tests/test_tinta_gesto.py`).
- **Permisos e inicio**: regla udev `tema/gesto/70-tinta-touchpad.rules` (`TAG+="uaccess"` para el touchpad), servicio
  de usuario `tinta-gesto.service`; ambos instalados por `aplicar-tinta.sh` (solo si hay touchpad). Paquete `python-evdev`.
- **Cima**: se quita la campana y el número de la pestaña, y la tarjeta Notificaciones de Inicio (el calendario ocupa el ancho).
  Se quita el modelo de notificaciones de `main.qml` si nada más lo usa.
- Las notificaciones emergentes (popups) de Plasma no se tocan.

## Fuera de alcance
Panel que sigue al dedo, «No molestar», agrupar por app, cambiar los popups.

## Para quien lo construya
Medidas finas, curva de animación, umbrales exactos del gesto (ajustar probando).

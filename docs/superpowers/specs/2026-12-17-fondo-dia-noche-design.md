# Fondos según el día y la noche (diseño corto)

## Para qué
El fondo rotativo elige ahora entre toda la carpeta a cualquier hora. El usuario quiere que de día salgan los
fondos claros y de noche los oscuros, con el paso marcado por la salida y la puesta del sol.

## Qué hace
- **Grupos por nombre** (en `~/Imágenes/Fondos de pantalla`): de día, los que empiezan por `claro-`; de noche, los
  `oscuro-` y todos los que no llevan prefijo (casi todos son oscuros; así no hay que renombrar nada).
  Si el grupo que toca está vacío, se elige entre todos.
- **Día o noche**: entre la salida y la puesta del sol del día, calculadas en local (algoritmo de la NOAA,
  sin red). Las coordenadas salen de la zona horaria del equipo (`timedatectl` → `/usr/share/zoneinfo/zone1970.tab`;
  Europe/Madrid → 40,40 N, 3,68 O). Se pueden fijar a mano en `~/.config/tinta-fondo.conf` (`lat=` y `lon=`).
- **Rotación de siempre** (`tinta-fondo.timer`, cada hora o lo que diga Cima): elige al azar dentro del grupo que toca.
  El botón «al azar» de Cima, igual.
- **Cambio en el momento**: un temporizador nuevo cada 10 min ejecuta `tinta-fondo-rotar --si-toca`, que solo
  cambia el fondo si el que hay no es del grupo del momento (así el atardecer no espera hasta una hora).
- **Fondo fijo**: si en Cima se apaga el cambio automático (o se pone uno concreto), se paran los dos temporizadores
  y no se toca nada. `tinta-fondo auto on|off` enciende o apaga ambos.

## Fuera de alcance
- Fundidos especiales al cambiar de grupo (se usa el fundido normal de Plasma).
- Más grupos (amanecer, atardecer…) o elegir el grupo por el brillo de la imagen.

## Enfoques considerados
- **A (elegido): coordenadas de la zona horaria**, con archivo para corregirlas. Sin red ni preguntas; desfase de
  unos minutos lejos de Madrid.
- B: preguntar la ciudad en el instalador. Exacto, pero otra pregunta más.
- C: localizar por internet. Descartado: saca la ubicación del equipo y depende de la red.

## Decisiones mías (corregibles)
- El cálculo del sol va en un script Python pequeño (`tinta-fondo-momento`, imprime `dia` o `noche`), con tests en
  `tests/test_tinta_fondo_momento.py`; `tinta-fondo-rotar` lo usa para filtrar.
- Si el fondo se cambia desde los ajustes de Plasma o Dolphin con el automático encendido y no es del grupo del
  momento, la comprobación de 10 min lo cambiará: con el automático encendido manda el día/noche.
- `instalar-fondo.sh` instala el script y el nuevo temporizador; el README lo explica.

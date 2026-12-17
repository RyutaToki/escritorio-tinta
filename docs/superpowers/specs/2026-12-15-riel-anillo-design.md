# Riel y Anillo: dock lateral y menú de inicio de Tinta

Fecha: 2026-12-15 · Estado: aprobado por el usuario (2026-12-15)

## Qué y por qué

El usuario quiere un menú de inicio (tecla Windows) que encaje con la personalización de Tinta en lugar de Kickoff,
y que la barra de apps de abajo (dock) pase a un lateral de la pantalla. Eligió entre maquetas
(`.superpowers/brainstorm/35081-1797374437/content/`):

- **Riel** (variante «Riel + panel», solo la barra vertical) como **nuevo dock**: sustituye por completo al dock de abajo.
- **Anillo** como **menú de inicio**: las apps salen a lo largo del anillo del reloj lateral (`org.tinta.reloj`).
  La simulación aprobada es `anillo-simulacion.html` y es la referencia visual y de comportamiento.

## Objetivos

1. Quitar el dock de abajo (panel inferior con Kickoff + `org.tinta.dock` + bandeja).
2. Riel vertical en el **borde izquierdo** con: botón de inicio (abre el Anillo), apps fijadas y ventanas abiertas
   (lo mismo que hace hoy `org.tinta.dock`: agrupar por app, punto de abierta/activa, estela al arrancar, clic que
   activa/minimiza, menú contextual Fijar/Cerrar, geometría publicada para la animación de minimizar) y la bandeja.
3. Anillo: la tecla Windows (y el botón del riel) lo abren. Comportamiento de la simulación:
   - el anillo se enciende en naranja, la hora se aparta y el fondo se oscurece desde la derecha;
   - las apps salen del anillo una tras otra y se colocan fuera de él; la elegida queda a las 9, más grande,
     con su nombre y descripción en grande dentro del anillo; el punto naranja se pone a su lado;
   - rueda / touchpad / ↑↓ giran; ←→ cambian de categoría (Todas, Fijadas, Juegos, Multimedia, Desarrollo, Sistema);
   - escribir busca; Intro abre; Esc o clic fuera cierra; botones de bloquear, suspender, reiniciar y apagar.
4. Todo instalable con clonar + `aplicar-tinta.sh` (como el resto del repo).

## No objetivos

- El panel que se abre al lado del riel (la otra mitad de «Riel + panel»): no se hace ahora.
- Gesto de touchpad para el Anillo.
- Cambiar Cima, avisos o el reloj (salvo lo que pida el encaje con el Anillo).

## Anti-objetivos (sería un fracaso aunque funcione)

- Que el Anillo tarde en salir o vaya a tirones: tiene que sentirse tan rápido como Kickoff.
- Que se pierda algo que el dock hace hoy (estela, punto, minimizar hacia el icono, menú contextual, bandeja).
- Que las ventanas maximizadas queden debajo del riel.

## Enfoques considerados

- **Riel como panel de Plasma vertical (elegido)**: panel `left`, flotante, «esquivar ventanas», con el mismo
  `org.tinta.dock` preparado para ir en vertical. Plasma reserva el hueco, la bandeja ya sabe ir en vertical y
  la animación de minimizar sigue funcionando. Alternativa descartada: ventana propia dibujada por un plasmoide
  (como Cima): habría que rehacer bandeja, reservas de espacio y tooltips.
- **Anillo como plasmoide lanzador (elegido)**: `org.tinta.anillo` declara `X-Plasma-Provides:
  org.kde.plasma.launchermenu`, así Plasma le entrega la tecla Windows igual que a Kickoff. Vive en el riel como
  botón de inicio y abre una ventana a pantalla completa transparente donde dibuja el anillo y las apps. Las apps,
  categorías y favoritas salen de los modelos de Kicker (`org.kde.plasma.private.kicker`: RootModel, RunnerModel
  para buscar), los mismos que usa Kickoff. Alternativa descartada: script de KWin (no tiene modelos de apps).

## Decisiones (llamadas mías, corregibles)

- **Lado**: izquierdo. La derecha ya es del reloj y de los avisos.
- **Columna de minimizadas**: se queda, pero pegada a la derecha del riel; la zona de maximizar
  (`IZQ` de `tinta-maximizar`) pasa a ser riel + columna. Confirmado por el usuario.
- **Orden en el riel** (de arriba abajo): botón de inicio · apps · separador · bandeja (abajo).
- **Segundo monitor**: el mismo riel en su borde izquierdo, ocultación automática (como el dock de arriba de ahora).
- **Anillo en pantallas sin reloj**: dibuja su propio anillo en el borde derecho de la pantalla en la que se abre.
- **Atajo de Kickoff**: Meta sigue igual; Meta+C (Cima) y Meta+N (avisos) no cambian.

## Lo que queda para quien lo construya

Tamaños exactos del riel (ancho ~62 como el alto del dock actual), cómo se oculta el reloj de debajo mientras el
Anillo está abierto (basta con el oscurecido o una señal al reloj), el texto de descripción de cada app
(`GenericName`/`Comment` del .desktop), y cuántas apps caben visibles en el arco.

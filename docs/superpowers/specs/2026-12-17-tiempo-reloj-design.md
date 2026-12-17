# El tiempo en el reloj lateral (diseño corto)

## Para qué
Ver de un vistazo el tiempo que hace sin abrir nada: bajo la fecha del reloj lateral, un icono pequeño y la
temperatura, con el mismo estilo que la fecha. El usuario delegó las decisiones.

## Qué hace
- Bajo «JUE · 17 DIC», una línea más: icono del tiempo (monocromo, color de la fecha) y «12°», con el espaciado de la
  fecha. De noche, iconos de noche (luna).
- Se actualiza cada 30 min. Sin conexión o si falla el servicio: se queda el último dato si tiene menos de 3 h;
  si no, la línea desaparece (nunca un error en pantalla).

## Cómo
- **Datos: Open-Meteo** (`api.open-meteo.com/v1/forecast`, `current=temperature_2m,weather_code,is_day`): sin
  cuenta ni clave. Elegido frente a los proveedores del widget del tiempo de KDE (piden buscar y elegir estación) y
  frente a servicios con clave.
- **Ubicación**: las mismas coordenadas que el fondo día/noche (`~/.config/tinta-fondo.conf` o la zona horaria:
  Madrid), redondeadas a 2 decimales. Es lo único que sale del equipo, y solo hacia Open-Meteo.
- `bin/tinta-tiempo` (Python, biblioteca estándar): imprime JSON de una línea `{"temp": 12, "icono": "...",
  "texto": "Nublado"}` o `{}`; guarda caché en `~/.cache/tinta-tiempo.json` y no vuelve a pedir antes de 25 min.
  Reutiliza `coordenadas()` de `tinta-fondo-momento` (instalado al lado). Códigos WMO → icono freedesktop
  (`weather-clear[-night]`, `weather-few-clouds[-night]`, `weather-clouds[-night]`, `weather-overcast`,
  `weather-fog`, `weather-showers-scattered`, `weather-showers`, `weather-freezing-rain`, `weather-snow`,
  `weather-storm`) y texto en español.
- `org.tinta.reloj`: un `P5.DataSource` ejecutable llama a `tinta-tiempo` al cargar y cada 30 min; la línea es un
  `Row` QML (icono + texto) colocado justo bajo la fecha que pinta `Esfera.qml`.
- Tests: `tests/test_tinta_tiempo.py` (traducción de códigos, caché, sin red, respuesta rota) con un servidor falso
  vía variable `TINTA_TIEMPO_URL`.

## Fuera de alcance
Previsión de varios días, avisos meteorológicos, unidades imperiales.

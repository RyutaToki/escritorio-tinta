# Steam con el aspecto de Tinta

```
tema/apps/steam/instalar-millennium.sh   # una vez (pide sudo)
tema/apps/steam/aplicar-steam.sh         # instala y activa el tema; reinicia Steam si estaba abierto
```

Usa [Millennium](https://github.com/SteamClientHomebrew/Millennium), que inyecta CSS/JS en la interfaz
del cliente de Steam (no toca los juegos).

## El tema (`Tinta/`)

- `cliente.css`
  - Sustituye las escalas del sistema de diseño de Steam: `--color-greyneutral-1…12` pasan a los
    neutros violeta tinta (`#0a090c` → `#b9b1a8`) y `--color-blue-1…12` al naranja de Tinta
    (`--color-blue-8` = `#e2582c`). Texto en crema `#f3efe9`.
  - Barras superior/inferior y de dirección en `#110f13`, fondo `#141216`.
  - Biblioteca: fondos, lista lateral, separadores y acentos (por nombres semánticos: `LibraryHome`,
    `UpdatesContainer`, `GameListHomeAndSearch`…).
  - Acentos que Steam fija en azul sin variables (pestaña activa, botón de anuncios, avisos).
- `tinta.js` — solo en la tienda y la comunidad (sus clases cambian con cada versión de la web):
  recorre la página y recolorea lo que esté pintado con los azules de Steam (botones → naranja,
  paneles y barras → `#1c1a1e`), respetando la transparencia de las capas que van sobre portadas.
  Vigila el contenido que se carga después.

Millennium aplica solo el **primer** patrón de `Patches` que coincide, por eso todo va en uno (`.*`).

## Notas

- **Transparencia**: la ventana de Steam es opaca (no tiene modo transparente como Tatakai), así que no lleva
  desenfoque. Better Blur DX la excluye a propósito (`WindowClasses=steam` en `aplicar-tinta.sh`).
- Las **esquinas redondeadas** ya las pone el efecto Rounded Corners como al resto de ventanas.
- El botón verde de **Jugar** se deja verde a propósito.
- Si una actualización de Steam rompe Millennium, Steam arranca con su aspecto normal; vuelve a ejecutar
  `instalar-millennium.sh` cuando haya versión nueva.
- Para inspeccionar la interfaz al retocar el tema: `steam -cef-enable-debugging` y abrir
  `http://127.0.0.1:8080`. Millennium borra el archivo `.cef-enable-remote-debugging` al arrancar, así que
  sin esa opción el puerto queda cerrado.

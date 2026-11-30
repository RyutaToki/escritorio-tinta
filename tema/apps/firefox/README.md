# Firefox con el aspecto de Tinta

Se instala solo al entrar en Tinta (`selector/tinta/al-entrar.sh` copia estos ficheros al perfil
por defecto de `~/.config/mozilla/firefox`) y se quita al salir. Los cambios se ven al reabrir Firefox.

- `user.js` — activa `userChrome.css`/`userContent.css`, modo oscuro y
  `browser.tabs.allow_transparent_browser` (sin él las páginas no pueden ser translúcidas).
  También vídeo por la gráfica (VA-API, sin AV1).
- `userChrome.css` — la ventana: barras de cristal a 0.68, pestañas en píldora con hilo naranja,
  barra de direcciones redonda, menús y barras de desplazamiento de Tinta.
- `userContent.css` — las páginas:
  - internas (`about:`: nueva pestaña, ajustes, extensiones…) de cristal con acento naranja;
  - **YouTube** de cristal (cabecera, menú, fondo); el vídeo sigue opaco y el «modo cine» se ve a través;
  - barras de desplazamiento con carril transparente (las webs que pintan las suyas mandan).

Notas:

- Una imagen `file://` no carga en `about:newtab` (Firefox la bloquea): por eso la nueva pestaña es
  cristal en vez de llevar el fondo de pantalla.
- Cada capa con fondo semitransparente suma opacidad: el cristal va en `html` y lo de dentro, transparente.
- No se aplica a todas las webs: casi todas pintan su fondo blanco y el texto quedaría ilegible.
  Para añadir otra web, copia el bloque `@-moz-document domain("youtube.com")` con su dominio.
- Las esquinas redondas las pone KWin (`firefox` en `Inclusions` de Rounded Corners, en `aplicar-tinta.sh`).

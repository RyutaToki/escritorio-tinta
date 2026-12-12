# Thunderbird con el aspecto de Tinta

Se instala solo al entrar en Tinta (`selector/tinta/al-entrar.sh` copia `user.js` y `userChrome.css` al perfil
por defecto de `~/.config/thunderbird`) y se quita al salir. Los cambios se ven al reabrir Thunderbird.

- `user.js` — activa `userChrome.css` y el modo oscuro.
- `userChrome.css` — cristal a 0.68 como Tatakai y Firefox (`widget.transparent-windows` en `user.js`; KWin lo desenfoca), panel de carpetas con píldora y hilo naranja,
  lista de mensajes en tarjetas, selección naranja, menús de Tinta. Thunderbird carga la misma hoja en
  `about:3pane` y `about:message`, por eso hay reglas para los paneles.
- El cuerpo de los correos no se toca: casi todos pintan fondo blanco.
- Las esquinas redondas las pone KWin (`thunderbird` en `Inclusions` de Rounded Corners, en `aplicar-tinta.sh`).
- Las capturas de una sola ventana (`spectacle -a`) pintan de blanco lo transparente: para ver el cristal, captura la pantalla entera.

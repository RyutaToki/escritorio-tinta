# Montar Tinta en un sistema recién instalado

Guía para dejar el escritorio como estaba tras formatear (CachyOS / Arch con KDE Plasma 6).

> Los scripts usan rutas fijas: el repo debe estar en `~/proyectos/escritorio-tinta` y algunos widgets
> (`Tema.js` y `disposicion.js`) apuntan a `/home/ryutatoki`. Con otro usuario, cambia esas rutas.

## 1. Paquetes

```bash
# Repos oficiales / CachyOS
sudo pacman -S --needed git base-devel kvantum inter-font librsvg xorg-xcursorgen imagemagick \
  pyside6 qt6-shadertools libnotify openrgb firefox thunderbird thunderbird-i18n-es-es \
  squashfs-tools vesktop-bin

# AUR (yay)
yay -S --needed --removemake kwin-effects-better-blur-dx kwin-effect-rounded-corners-git padctl-bin otf-space-grotesk
```

- **Millennium** (tema de Steam): `tema/apps/steam/instalar-millennium.sh` (parchea el paquete de AUR, que viene sin
  las bibliotecas de 64 bits).
- **Space Grotesk** (`otf-space-grotesk`): la letra de la hora del reloj lateral; sin ella el Canvas cae a una letra diminuta.
- **Tatakai**: AppImage en `~/Aplicaciones/Tatakai/Tatakai.AppImage`.
- Tras cada actualización de KWin/Plasma los dos efectos de AUR dejan de cargar (se pierde el cristal y las esquinas):
  `yay -S --rebuild kwin-effects-better-blur-dx kwin-effect-rounded-corners-git` y reiniciar la sesión.

## 2. Archivos que no están en el repo

Copiar desde la copia de seguridad antes de aplicar el tema:

| Qué | Dónde |
|---|---|
| Fondo base de Tinta | `~/Imágenes/Fondos/tinta-fondo.jpg` |
| Fondos que rotan cada hora | `~/Imágenes/Fondos de pantalla/` |
| Perfiles del selector (incluido el otro escritorio) | `~/.local/share/escritorios/` |
| Récords de Crono Elden (si son más nuevos que los del repo) | `~/.local/share/crono-elden/splits.json` |

## 3. Tema

```bash
mkdir -p ~/proyectos && cd ~/proyectos
git clone https://github.com/RyutaToki/escritorio-tinta.git
cd escritorio-tinta
./instalar-plasmoides.sh
./aplicar-tinta.sh            # tema, iconos, cursor, Kvantum, KWin, Konsole, apps, RGB, apagado, fondo rotativo
programas/instalar-programas.sh   # Crono Elden, arreglar-pixel, cambiar-audio (F8)
```

Después, cerrar sesión y volver a entrar (o reiniciar) para que KWin cargue los efectos y Plasma la disposición.

## 4. Aplicaciones

- **Firefox y Thunderbird**: el tema se copia al perfil por defecto al entrar en Tinta. Si el perfil se creó
  después de `aplicar-tinta.sh`, abre y cierra la app una vez y ejecuta `~/.local/share/escritorios/tinta/al-entrar.sh`.
- **Steam**: con Steam cerrado, `tema/apps/steam/aplicar-steam.sh`.
- **Discord (Vesktop)**: con Vesktop cerrado, `tema/apps/discord/aplicar-discord.sh` (lo llama `aplicar-tinta.sh`).
- **Tatakai**: `tema/apps/tatakai/aplicar-tatakai.sh` y la paleta a mano (ver su README).
- **Mando (Vader 5 Pro)**: app aparte, [vader5-padctl-gui](https://github.com/RyutaToki/vader5-padctl-gui)
  (`./instalar.sh`); elige sola el tema Tinta.

## 5. Comprobar

- Ventanas, dock y menús con desenfoque y esquinas redondas → si no, paso 1 (reconstruir los efectos).
- Ratón y teclado en naranja → `systemctl --user status tinta-rgb`.
- El fondo cambia cada hora → `systemctl --user list-timers tinta-fondo.timer`.
- F8 cambia la salida de sonido; F5 hace split en Crono Elden.
- Ensayo de la despedida sin apagar: `tinta-despedida --ensayo`.

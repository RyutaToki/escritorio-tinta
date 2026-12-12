# Aplicaciones a juego con Tinta

Cada carpeta lleva el tema de una aplicación y un README con cómo se aplica.
Todas siguen la misma idea que el escritorio: cristal oscuro con opacidad **0.68**
(Better Blur DX desenfoca lo que hay detrás), esquinas de 10 px y acento naranja `#e2582c`.

| Carpeta | Cómo se aplica |
|---|---|
| `firefox/` | Solo, al entrar en Tinta (`selector/tinta/al-entrar.sh`); se quita al salir. Reabre Firefox. |
| `tatakai/` | `aplicar-tatakai.sh` (y el tema de colores a mano, ver su README). |
| `steam/` | `instalar-millennium.sh` una vez, luego `aplicar-steam.sh`. |
| `thunderbird/` | Solo, al entrar en Tinta (`selector/tinta/al-entrar.sh`); se quita al salir. Reabre Thunderbird. |
| `discord/` | Vesktop (Vencord): `aplicar-discord.sh` con Vesktop cerrado; lo llama `aplicar-tinta.sh`. |

Las apps que dibujan su propia barra de título (Firefox, Thunderbird, Tatakai) necesitan estar en
`Inclusions` del efecto Rounded Corners; `aplicar-tinta.sh` las pone.

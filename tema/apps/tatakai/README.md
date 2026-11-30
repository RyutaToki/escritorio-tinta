# Tatakai con el aspecto de Tinta

```
tema/apps/tatakai/aplicar-tatakai.sh            # AppImage en ~/Aplicaciones/Tatakai/
tema/apps/tatakai/aplicar-tatakai.sh /ruta/Tatakai.AppImage
```

Qué hace:

- **Ventana transparente**: copia `backdrop.json` (`{"mode":"transparent","opacity":0.68}`) a `~/.config/Tatakai/`.
  Es un modo propio de Tatakai en Linux; Better Blur DX desenfoca lo que hay detrás.
- **Esquinas redondeadas**: añade `tatakai` a `Inclusions` del efecto Rounded Corners
  (Tatakai no tiene decoración de KWin, dibuja su propia barra de título).
- **Barra de desplazamiento**: parchea `app.asar` dentro del AppImage para que el carril use
  `hsl(var(--background)/0.68)` en vez del fondo opaco (era la franja negra del borde derecho).
  Parche del mismo tamaño en bytes; el AppImage original se guarda como `Tatakai.AppImage.original`.
  **Cada actualización de Tatakai sustituye el AppImage y deshace el parche**: vuelve a ejecutar el script.
  Si cambias la opacidad en `backdrop.json`, vuelve a ejecutarlo para que el carril siga igualado.
  Necesita `squashfs-tools`.

## Tema de colores (a mano, una vez)

Tatakai guarda los temas personalizados en su almacenamiento interno, así que se crean desde la app:

1. Ajustes (engranaje abajo a la izquierda) → **Apariencia** → pestaña **Tema**.
2. Elige **Midnight** en la lista y pulsa **Crear tema**. Nombre: `Tinta` → **Crear**.
3. Baja hasta **Colores del tema**, despliégalo y pon cada color (el selector admite R, G, B):

| Campo | Hex | RGB |
|---|---|---|
| Primario | `#e2582c` | 226 88 44 |
| Texto primario | `#ffffff` | 255 255 255 |
| Secundario | `#9c4426` | 156 68 38 |
| Texto secundario | `#ffffff` | 255 255 255 |
| Acento | `#f08a5d` | 240 138 93 |
| Fondo | `#141216` | 20 18 22 |
| Texto | `#f3efe9` | 243 239 233 |
| Tarjetas | `#18161b` | 24 22 27 |
| Texto de tarjeta | `#f3efe9` | 243 239 233 |
| Superficie tenue | `#221f25` | 34 31 37 |
| Texto tenue | `#b9b1a8` | 185 177 168 |
| Borde | `#2a272d` | 42 39 45 |
| Cristal | `#1c1a1e` | 28 26 30 |
| Brillo primario | `#e2582c` | 226 88 44 |
| Brillo secundario | `#f08a5d` | 240 138 93 |
| Superficie | `#110f13` | 17 15 19 |
| Superficie al pasar | `#221f25` | 34 31 37 |
| Fondo lateral | `#0e0d10` | 14 13 16 |
| Borde lateral | `#221f25` | 34 31 37 |

4. Sube y pulsa **Guardar**.

Los mismos valores están en `paleta-tinta.json`. Primario y Brillo primario son el naranja de Tinta,
el mismo `#e2582c` del perfil RGB de ratón y teclado.

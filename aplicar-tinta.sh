#!/usr/bin/env bash
# Monta el escritorio «Liquid Glass · Tinta» desde cero (temas, KWin, disposición) y lo guarda como perfil «tinta».
set -u
cd "$(dirname "$0")"
P="$HOME/.local/share/escritorios"
FONDO="$HOME/Imágenes/Fondos/tinta-fondo.jpg"
# Utilidades de los widgets y el selector de escritorios (en un sistema recién instalado aún no están)
mkdir -p ~/.local/bin
for f in tinta-borrar-cache tinta-limpiar tinta-notas tinta-fondo tinta-sistema tinta-tiempo; do install -m755 bin/$f ~/.local/bin/$f; done
install -m755 selector/cambiar-escritorio ~/.local/bin/cambiar-escritorio
export PATH="$HOME/.local/bin:$PATH"
# Las que piden permisos (pkexec) van a /usr/local/bin con su política de polkit
for f in tinta-liberar-memoria tinta-paccache; do
  cmp -s bin/$f /usr/local/bin/$f || sudo install -m755 bin/$f /usr/local/bin/$f; done
for f in bin/org.tinta.*.policy; do
  cmp -s "$f" "/usr/share/polkit-1/actions/$(basename "$f")" || sudo install -m644 "$f" /usr/share/polkit-1/actions/; done
# Guardar el escritorio que hubiera antes en su perfil
[ "$(cat "$P/actual" 2>/dev/null)" != tinta ] && cambiar-escritorio --guardar && { [ -x "$P/$(cat "$P/actual")/al-salir.sh" ] && "$P/$(cat "$P/actual")/al-salir.sh"; }
# Equipo: portátil o sobremesa. Lo único que cambia son las cosas propias del portátil: los gestos del touchpad
# (avisos y minimizadas con dos dedos, sin el zoom de pantalla que chocaba con ellos), desenfoque más ligero, batería y
# red a la vista y sin RGB. Todo lo demás es igual en los dos.
# TINTA_PORTATIL=0/1 lo fuerza; si no, se pregunta (por defecto lo elegido la última vez, o lo que diga el chasis).
EQUIPO="$HOME/.config/tinta-equipo"
elegir_equipo() {
  local def r
  def=$(cat "$EQUIPO" 2>/dev/null)
  [ "$def" = 0 ] || [ "$def" = 1 ] || def=$( [ "$(hostnamectl chassis 2>/dev/null)" = laptop ] && echo 1 || echo 0)
  if [ -t 0 ]; then
    { echo "¿En qué equipo se instala Tinta?"
      echo "  1) Portátil  (gestos del touchpad, desenfoque ligero, batería y red a la vista)"
      echo "  2) Sobremesa (sin las funciones del touchpad)"; } >&2
    read -r -p "Elige 1 o 2 [$([ "$def" = 1 ] && echo 1 || echo 2)]: " r
    case "$r" in 1) def=1 ;; 2) def=0 ;; esac
  fi
  echo "$def"
}
PORTATIL=${TINTA_PORTATIL:-$(elegir_equipo)}
[ "$PORTATIL" = 1 ] || PORTATIL=0
echo "$PORTATIL" > "$EQUIPO"
export TINTA_PORTATIL=$PORTATIL   # instalar-plasmoides.sh (modo ahorro de los widgets) usa lo mismo
if [ "$PORTATIL" = 1 ]; then echo "Modo portátil: gestos del touchpad, desenfoque ligero, batería y red en el dock, sin RGB."
else echo "Modo sobremesa: sin las funciones del touchpad."; fi
./instalar-plasmoides.sh >/dev/null
W="kwriteconfig6 --file"
# Aspecto general
$W kdeglobals --group General --key ColorScheme Tinta
# Sin AccentColor forzado: el naranja ya viene del esquema (selección) y el acento forzado pisaba ForegroundActive,
# que Dolphin mezcla para la barra del modo selección (salía oliva). Así esa barra queda gris grafito.
$W kdeglobals --group General --key AccentColor --delete
$W kdeglobals --group General --key font "Inter,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
$W kdeglobals --group General --key menuFont "Inter,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
$W kdeglobals --group General --key toolBarFont "Inter,9,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
$W kdeglobals --group General --key smallestReadableFont "Inter,8,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
$W kdeglobals --group WM --key activeFont "Inter,10,-1,5,500,0,0,0,0,0,0,0,0,0,0,1"
$W kdeglobals --group KDE --key widgetStyle kvantum
python3 -I tema/construir-iconos.py >/dev/null
mkdir -p ~/.local/share/icons && rm -rf ~/.local/share/icons/Tinta && cp -a tema/iconos/Tinta ~/.local/share/icons/Tinta
$W kdeglobals --group Icons --key Theme Tinta
$W kdeglobals --group KDE --key AnimationDurationFactor 0.85
python3 -I tema/construir-kvantum.py >/dev/null
mkdir -p ~/.config/Kvantum && rm -rf ~/.config/Kvantum/TintaGlass && cp -a tema/TintaGlass ~/.config/Kvantum/TintaGlass
mkdir -p ~/.config/Kvantum; printf '[General]\ntheme=TintaGlass\n' > ~/.config/Kvantum/kvantum.kvconfig
$W plasmarc --group Theme --key name tinta
# Cursor: Bibata-Tinta (Bibata Modern en tinta, filo crema y acento naranja). Tinta-cursor (el propio, generado) queda instalado como alternativa.
python3 -I tema/construir-cursor.py >/dev/null
mkdir -p ~/.icons
for c in Tinta-cursor Bibata-Tinta; do
  rm -rf ~/.local/share/icons/$c && cp -a tema/cursor/$c ~/.local/share/icons/ && ln -sfn ~/.local/share/icons/$c ~/.icons/$c
done
$W kcminputrc --group Mouse --key cursorTheme Bibata-Tinta
# KWin: desenfoque fuerte, esquinas redondeadas, decoración Breeze; fuera los efectos/scripts de ESTACIÓN
# Desenfoque: Better Blur DX (AUR kwin-effects-better-blur-dx) en vez del de KWin, forzado en todas las ventanas
# (así Dolphin y las apps Kvantum translúcidas también son de cristal). Si no está instalado, el de KWin.
if [ -e /usr/lib/qt6/plugins/kwin/effects/plugins/better_blur_dx.so ]; then
  $W kwinrc --group Plugins --key blurEnabled false
  $W kwinrc --group Plugins --key better_blur_dxEnabled true
  if [ "$PORTATIL" = 1 ]; then FUERZA=9 RUIDO=0; else FUERZA=13 RUIDO=2; fi
  for kv in BlurStrength=$FUERZA NoiseStrength=$RUIDO CornerRadius=10 BlurMatching=false BlurNonMatching=true BlurMenus=true BlurDocks=false; do
    $W kwinrc --group Effect-better-blur-dx --key "${kv%%=*}" "${kv#*=}"; done
  # Clases que se tratan al revés (sin desenfoque): Steam y la capa del cursor de la despedida al apagar
  $W kwinrc --group Effect-better-blur-dx --key WindowClasses "$(printf 'steam\ntinta-cursor')"
else
  $W kwinrc --group Plugins --key blurEnabled true
fi
# Dolphin: barra de estado a lo ancho (la flotante se pintaba como un recuadro opaco sobre el cristal)
$W dolphinrc --group General --key ShowStatusBar FullWidth
$W kwinrc --group Plugins --key contrastEnabled true
$W kwinrc --group Plugins --key kwin4_effect_shapecornersEnabled true
# Esquinas: mismo radio que el desenfoque (10) y filo crema tenue en vez del contorno negro por defecto
for kv in Size=10 InactiveCornerRadius=10 OutlineColor=243,239,233 InactiveOutlineColor=243,239,233 \
          ActiveOutlineAlpha=38 InactiveOutlineAlpha=22 OutlineThickness=1 InactiveOutlineThickness=1 \
          SecondOutlineThickness=0 InactiveSecondOutlineThickness=0; do
  $W kwinrc --group Round-Corners --key "${kv%%=*}" "${kv#*=}"; done
# Apps sin decoración de KWin (dibujan su propia barra de título): esquinas también (ver tema/apps/)
$W kwinrc --group Round-Corners --key Inclusions tatakai,firefox,thunderbird
# Si el paquete de esquinas se compiló para otro KWin no carga: tema/kwin/reconstruir-esquinas.sh
journalctl --user -b -o cat 2>/dev/null | grep -q 'shapecorners.*built for a different version' \
  && echo "AVISO: Rounded Corners no carga con este KWin. Ejecuta tema/kwin/reconstruir-esquinas.sh"
for x in neongrid-entornos neongrid-juegos neongrid_halo; do $W kwinrc --group Plugins --key ${x}Enabled false; done
# Minimizar hacia el lateral (tinta-minimizar); cerrar desintegrando en polvo (efecto propio; abrir: zoom suave)
mkdir -p ~/.local/share/kwin/effects
for e in tinta-desintegrar tinta-apagado tinta-bienvenida tinta-minimizar tinta-avisos; do rm -rf ~/.local/share/kwin/effects/$e && cp -a tema/kwin/$e ~/.local/share/kwin/effects/; done
# Minimizar: en vez de la lámpara mágica hacia el dock, tinta-minimizar la lleva al lateral, al hueco de su miniatura
$W kwinrc --group Plugins --key magiclampEnabled false
# Portátil: sin zoom de pantalla (su gesto de touchpad chocaba con los de Tinta). Sobremesa: el zoom como venga en KDE.
if [ "$PORTATIL" = 1 ]; then $W kwinrc --group Plugins --key zoomEnabled false
else $W kwinrc --group Plugins --key zoomEnabled --delete; fi
$W kwinrc --group Plugins --key tinta-minimizarEnabled true
$W kwinrc --group Plugins --key squashEnabled false
$W kwinrc --group Plugins --key scaleEnabled false
$W kwinrc --group Plugins --key tinta-desintegrarEnabled true
# Bienvenida al entrar: el fondo y el Riel se forman desde el polvo (solo actúa en el primer minuto de la sesión)
$W kwinrc --group Plugins --key tinta-bienvenidaEnabled true
# Panel de avisos y notificaciones: entran y salen deslizándose por la derecha
$W kwinrc --group Plugins --key tinta-avisosEnabled true
# Ventanas minimizadas como miniaturas en el borde izquierdo (al estilo del Organizador visual de macOS)
mkdir -p ~/.local/share/kwin/scripts
rm -rf ~/.local/share/kwin/scripts/tinta-minimizadas && cp -a tema/kwin/tinta-minimizadas ~/.local/share/kwin/scripts/
# Sobremesa: no hay gesto de dos dedos para sacarla; el aviso de Windows+X lo dice así
[ "$PORTATIL" = 1 ] || sed -i 's/Minimizadas escondidas · 2 dedos desde el borde izquierdo/Minimizadas escondidas · Windows+X para verlas/' \
  ~/.local/share/kwin/scripts/tinta-minimizadas/contents/ui/main.qml
$W kwinrc --group Plugins --key tinta-minimizadasEnabled true
rm -rf ~/.local/share/kwin/scripts/tinta-maximizar && cp -a tema/kwin/tinta-maximizar ~/.local/share/kwin/scripts/
$W kwinrc --group Plugins --key tinta-maximizarEnabled true
# Sin las reglas de transparencia de ESTACIÓN (sin desenfoque, Dolphin se veía lechoso)
cp -f tema/kwinrulesrc ~/.config/kwinrulesrc
$W kwinrc --group Effect-blur --key BlurStrength $([ "$PORTATIL" = 1 ] && echo 9 || echo 13)
$W kwinrc --group Effect-blur --key NoiseStrength $([ "$PORTATIL" = 1 ] && echo 0 || echo 2)
$W kwinrc --group org.kde.kdecoration2 --key library org.kde.breeze
$W kwinrc --group org.kde.kdecoration2 --key theme Breeze
# Atajos: Windows+Q cierra la ventana (además de Alt+F4); se le quita a Plasma, que lo usaba para el selector de actividades.
# Si kglobalaccel está en marcha se cambia por DBus (aplica al momento); si no, en el archivo.
cerrar_q() {
    gdbus call --session --dest org.kde.kglobalaccel --object-path /kglobalaccel --method org.kde.KGlobalAccel.setForeignShortcutKeys \
        "['plasmashell','manage activities','plasmashell','Mostrar el selector de actividad']" "@a(ai) []" >/dev/null 2>&1 &&
    gdbus call --session --dest org.kde.kglobalaccel --object-path /kglobalaccel --method org.kde.KGlobalAccel.setForeignShortcutKeys \
        "['kwin','Window Close','KWin','Cerrar la ventana']" "[([150994995, 0, 0, 0],), ([268435537, 0, 0, 0],)]" >/dev/null 2>&1   # Alt+F4, Meta+Q
}
cerrar_q || {
    $W kglobalshortcutsrc --group plasmashell --key "manage activities" "none,Meta+Q,Mostrar el selector de actividad"
    $W kglobalshortcutsrc --group kwin --key "Window Close" $'Alt+F4\tMeta+Q,Alt+F4,Cerrar la ventana'
}
# Pantalla de bloqueo con el mismo fondo
$W kscreenlockerrc --group Greeter --key WallpaperPlugin org.kde.image
$W kscreenlockerrc --group Greeter --group Wallpaper --group org.kde.image --group General --key Image "file://$FONDO"
$W kscreenlockerrc --group Greeter --group Wallpaper --group org.kde.image --group General --key FillMode 2
qdbus6 org.kde.KWin /KWin reconfigure >/dev/null; cambiar-escritorio --efectos
# El esquema tiene que estar instalado para que plasma-apply-colorscheme lo encuentre (si no, se quedaban los colores de ESTACIÓN)
# y, si kdeglobals ya dice «Tinta» (lo escribe arriba), no aplica nada: se pasa antes por BreezeDark para forzarlo.
mkdir -p ~/.local/share/color-schemes && cp -f tema/Tinta.colors ~/.local/share/color-schemes/
plasma-apply-colorscheme BreezeDark >/dev/null 2>&1
plasma-apply-colorscheme Tinta >/dev/null 2>&1
python3 -I tema/construir-tema.py >/dev/null
rm -rf ~/.cache/plasma_theme_tinta* ~/.cache/ksvg-elements ~/.cache/plasmashell/qmlcache
mkdir -p ~/.local/share/plasma/desktoptheme && rm -rf ~/.local/share/plasma/desktoptheme/tinta && cp -a tema/plasma-tinta ~/.local/share/plasma/desktoptheme/tinta
plasma-apply-desktoptheme tinta >/dev/null 2>&1
plasma-apply-cursortheme Bibata-Tinta >/dev/null 2>&1
/usr/lib/plasma-changeicons Tinta >/dev/null 2>&1
# Konsole: perfil Tinta, pestañas de cristal solo cuando hay más de una, sin barras ni menú
# (konsolerc va en los perfiles del selector; si el de fuera aún no lo tenía, se guarda ahora el actual)
for d in "$P"/*/config; do [ "$d" = "$P/tinta/config" ] || [ -e "$d/konsolerc" ] || cp -a ~/.config/konsolerc "$d/konsolerc" 2>/dev/null; done
mkdir -p "$P/tinta" && cp -f selector/tinta/al-entrar.sh selector/tinta/al-salir.sh "$P/tinta/"
$W konsolerc --group "Desktop Entry" --key DefaultProfile Tinta.profile
$W konsolerc --group KonsoleWindow --key ShowMenuBarByDefault false
$W konsolerc --group KonsoleWindow --key ShowWindowTitleOnTitleBar true
$W konsolerc --group TabBar --key TabBarVisibility ShowTabBarWhenNeeded
$W konsolerc --group TabBar --key NewTabButton false
$W konsolerc --group TabBar --key CloseTabButton None
$W konsolerc --group TabBar --key ExpandTabWidth false
$W konsolerc --group TabBar --key TabBarUseUserStyleSheet true
$W konsolerc --group TabBar --key TabBarUserStyleSheetFile "file://$PWD/tema/konsole/pestanas.css"
# Discord (Vesktop + Vencord): tema Tinta
tema/apps/discord/aplicar-discord.sh
$W breezerc --group Common --key OutlineCloseButton false
$W breezerc --group Windeco --key DrawTitleBarSeparator false
# El RGB de ESTACIÓN no debe arrancar con la sesión cuando el escritorio es Tinta (cambia cursor y acento)
mkdir -p ~/.config/systemd/user/neongrid-rgb.service.d
cat > ~/.config/systemd/user/neongrid-rgb.service.d/tinta.conf <<'FIN'
[Service]
ExecCondition=/bin/sh -c '[ "$$(cat %h/.local/share/escritorios/actual 2>/dev/null)" != tinta ]'
# ExecStopPost se ejecuta aunque la condición salte el arranque: sin esto, cada inicio de sesión en Tinta
# volvía a poner el cursor NeonGrid y el acento rojo (--restaurar).
ExecStopPost=
ExecStopPost=/bin/sh -c '[ "$$(cat %h/.local/share/escritorios/actual 2>/dev/null)" = tinta ] || exec %h/.local/bin/neongrid-rgb --restaurar'
FIN
# RGB de Tinta al iniciar sesión (ratón y teclado en naranja; placa y gráfica apagadas)
mkdir -p ~/.local/bin ~/.config/systemd/user
cp -f tema/rgb/tinta-rgb.sh ~/.local/bin/tinta-rgb
cp -f tema/rgb/tinta-rgb.service ~/.config/systemd/user/tinta-rgb.service
systemctl --user daemon-reload
if command -v openrgb >/dev/null; then systemctl --user enable tinta-rgb.service 2>/dev/null
else systemctl --user disable tinta-rgb.service 2>/dev/null; fi   # sin OpenRGB (p. ej. el portátil) no hay nada que encender
# Gestos del touchpad (tinta-gesto): dos dedos desde el borde derecho abren los avisos y desde el izquierdo sacan las
# minimizadas. Solo en el portátil; en el sobremesa se quita si estaba de antes.
if [ "$PORTATIL" = 1 ]; then
  pacman -Q python-evdev >/dev/null 2>&1 || sudo pacman -S --needed --noconfirm python-evdev
  cmp -s tema/gesto/70-tinta-touchpad.rules /etc/udev/rules.d/70-tinta-touchpad.rules || {
    sudo install -m644 tema/gesto/70-tinta-touchpad.rules /etc/udev/rules.d/
    sudo udevadm control --reload && sudo udevadm trigger --subsystem-match=input; }
  install -m755 bin/tinta-gesto ~/.local/bin/tinta-gesto
  cp -f tema/gesto/tinta-gesto.service ~/.config/systemd/user/tinta-gesto.service
  systemctl --user daemon-reload; systemctl --user enable tinta-gesto.service 2>/dev/null
else
  systemctl --user disable --now tinta-gesto.service 2>/dev/null
  rm -f ~/.config/systemd/user/tinta-gesto.service ~/.local/bin/tinta-gesto
  rm -rf ~/.config/systemd/user/tinta-gesto.service.d
  [ -e /etc/udev/rules.d/70-tinta-touchpad.rules ] && sudo rm -f /etc/udev/rules.d/70-tinta-touchpad.rules
  systemctl --user daemon-reload
fi
"$P/tinta/al-entrar.sh"
# Apagado: cierra los programas que bloquean (Steam) y despide el escritorio en polvo
tema/apagado/instalar-apagado.sh
# Fondo rotativo: cada hora el mismo fondo en escritorio, bloqueo, inicio de sesión y cristal de los widgets
tema/fondo/instalar-fondo.sh
# Aviso de volumen, brillo… en el anillo del reloj (lo carga plasmashell al reiniciarse, más abajo)
tema/osd/instalar-osd.sh
# Pantalla de bloqueo con el anillo del reloj en el centro (se nota desde el siguiente inicio de sesión)
tema/bloqueo/instalar-bloqueo.sh
# Alt+Tab en abanico, sobre el anillo del reloj
tema/abanico/instalar-abanico.sh
# Arranque (Plymouth): la gota de tinta que abre el anillo del reloj (regenera el initramfs)
tema/arranque/instalar-arranque.sh
# Disposición
DISP=$(cat tema/disposicion.js)
# En el portátil la batería, la red y el volumen se quedan a la vista en el dock
[ "$PORTATIL" = 1 ] && DISP=$(printf '%s\n' "$DISP" | sed -E 's/"org\.kde\.plasma\.(battery|networkmanagement|volume)",[[:space:]]*//g')
qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$DISP"
sleep 2
systemctl --user stop plasma-plasmashell   # al cerrarse reescribe su configuración: editar después
# Paneles translúcidos (deja ver el cristal y el desenfoque)
for g in $(grep -oE '^\[PlasmaViews\]\[Panel [0-9]+\]$' ~/.config/plasmashellrc | grep -oE '[0-9]+'); do
  $W plasmashellrc --group PlasmaViews --group "Panel $g" --key panelOpacity 2
done
systemctl --user start plasma-plasmashell
# Tatakai (si está instalado): transparente, esquinas y barra de desplazamiento a juego
[ -f "$HOME/Aplicaciones/Tatakai/Tatakai.AppImage" ] && tema/apps/tatakai/aplicar-tatakai.sh
# Steam (si Millennium está instalado): tema Tinta. Con Steam abierto no se toca, para no cortar una partida
if [ -e /usr/lib/millennium/libmillennium_x64.so ]; then
  if pgrep -x steam >/dev/null; then echo "Steam está abierto: ciérralo y ejecuta tema/apps/steam/aplicar-steam.sh"
  else tema/apps/steam/aplicar-steam.sh; fi
fi
echo tinta > "$P/actual"
[ "$PORTATIL" = 1 ] && systemctl --user restart --no-block tinta-gesto.service 2>/dev/null
cambiar-escritorio --guardar
echo "Tinta aplicado."

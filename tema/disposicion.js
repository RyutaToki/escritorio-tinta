// Disposición del escritorio Tinta (se ejecuta con evaluateScript de plasmashell).
var FONDO = "file:///home/ryutatoki/Imágenes/Fondos/tinta-fondo.jpg";
panels().forEach(function (p) { p.remove(); });
var ds = desktops();
for (var i = 0; i < ds.length; i++) {
    var d = ds[i];
    d.widgets().forEach(function (w) { w.remove(); });
    d.wallpaperPlugin = "org.kde.image";
    d.currentConfigGroup = ["Wallpaper", "org.kde.image", "General"];
    d.writeConfig("Image", FONDO);
    d.writeConfig("FillMode", 2);
    d.currentConfigGroup = ["General"];
    d.writeConfig("showToolbox", false);
    var g = screenGeometry(d.screen);
    // Cima (panel que baja desde arriba): el widget no se ve; dibuja su propia ventana flotante arriba en el centro.
    // Reloj lateral: ocupa todo el alto del borde derecho de la pantalla principal (el anillo asoma por el borde).
    if (d.screen === 0) d.addWidget("org.tinta.reloj", g.width - Math.round(g.height * 0.47), 0, Math.round(g.height * 0.47), g.height);
    if (d.screen === 0) { var cima = d.addWidget("org.tinta.cima", 0, g.height - 2, 1, 1); cima.globalShortcut = "Meta+C"; }
    // Avisos (notificaciones): tampoco se ve; su ventana entra por la derecha con Meta+N o dos dedos desde el borde del touchpad.
    if (d.screen === 0) { var avisos = d.addWidget("org.tinta.avisos", 2, g.height - 2, 1, 1); avisos.globalShortcut = "Meta+N"; }
}
// Dock
var dock = new Panel;
dock.location = "bottom"; dock.height = 62; dock.lengthMode = "fit"; dock.alignment = "center";
dock.hiding = "dodgewindows"; dock.floating = true;
var menu = dock.addWidget("org.kde.plasma.kickoff");
menu.currentConfigGroup = ["General"]; // imagen no cuadrada con ruta absoluta: Kickoff la escala al alto del dock en vez de redondearla a 32 px
menu.writeConfig("icon", "/home/ryutatoki/.local/share/escritorio-tinta/menu.svg");
// Dock propio (org.tinta.dock): la estela naranja recorre el icono mientras la app arranca
var tareas = dock.addWidget("org.tinta.dock");
tareas.currentConfigGroup = ["General"];
tareas.writeConfig("launchers", ["applications:org.kde.dolphin.desktop", "applications:firefox.desktop", "applications:tinta-claude.desktop",
    "applications:steam.desktop", "applications:com.github.th-ch.youtube-music.desktop", "applications:org.kde.konsole.desktop"]);
dock.addWidget("org.kde.plasma.marginsseparator");
var bandeja = dock.addWidget("org.kde.plasma.systemtray");
// Bandeja: todo dentro del desplegable (^); en el dock solo queda la flecha. Los que piden atención siguen asomando.
bandeja.currentConfigGroup = ["General"];
// (lista explícita: al crear el dock la bandeja aún no ha rellenado knownItems)
bandeja.writeConfig("hiddenItems", ["org.kde.kdeconnect", "org.kde.plasma.bluetooth", "org.kde.plasma.cameraindicator",
    "org.kde.plasma.clipboard", "org.kde.plasma.devicenotifier", "org.kde.plasma.manage-inputmethod", "org.kde.plasma.mediacontroller",
    "org.kde.plasma.notifications", "org.kde.plasma.keyboardindicator", "org.kde.plasma.weather", "org.kde.kscreen",
    "org.kde.plasma.battery", "org.kde.plasma.brightness", "org.kde.plasma.dwellclicker", "org.kde.plasma.keyboardlayout",
    "org.kde.plasma.networkmanagement", "org.kde.plasma.volume",
    "TelegramDesktop", "Cachy-Update", "steam", "chrome_status_icon_1", "KDE Connect Indicator"].join(","));
bandeja.writeConfig("shownItems", "");
// Sin el applet de notificaciones de Plasma: las emergentes y el historial los lleva org.tinta.avisos.
bandeja.writeConfig("extraItems", ["org.kde.kdeconnect", "org.kde.plasma.bluetooth", "org.kde.plasma.cameraindicator",
    "org.kde.plasma.clipboard", "org.kde.plasma.devicenotifier", "org.kde.plasma.manage-inputmethod", "org.kde.plasma.mediacontroller",
    "org.kde.plasma.keyboardindicator", "org.kde.plasma.weather", "org.kde.kscreen", "org.kde.plasma.battery",
    "org.kde.plasma.brightness", "org.kde.plasma.dwellclicker", "org.kde.plasma.keyboardlayout",
    "org.kde.plasma.networkmanagement", "org.kde.plasma.volume"].join(","));
bandeja.writeConfig("showAllItems", false);
// Copia del dock en el borde superior del segundo monitor (el de arriba), oculta automáticamente
if (screenCount > 1) {
    var dock2 = new Panel("org.kde.panel"); dock2.screen = 1;
    dock2.location = "top"; dock2.height = 62; dock2.lengthMode = "fit"; dock2.alignment = "center";
    dock2.hiding = "autohide"; dock2.floating = true; dock2.opacity = "translucent";
    var menu2 = dock2.addWidget("org.kde.plasma.kickoff");
    menu2.currentConfigGroup = ["General"];
    menu2.writeConfig("icon", "/home/ryutatoki/.local/share/escritorio-tinta/menu.svg");
    tareas.currentConfigGroup = ["General"];
    var tareas2 = dock2.addWidget("org.tinta.dock");
    tareas2.currentConfigGroup = ["General"];
    tareas2.writeConfig("launchers", String(tareas.readConfig("launchers")).split(",")); // readConfig da un texto: hay que volver a hacerlo lista
    dock2.addWidget("org.kde.plasma.marginsseparator");
    var bandeja2 = dock2.addWidget("org.kde.plasma.systemtray");
    bandeja2.currentConfigGroup = ["General"];
    ["hiddenItems", "shownItems", "showAllItems", "extraItems"].forEach(function (k) { bandeja2.writeConfig(k, bandeja.readConfig(k)); });
}

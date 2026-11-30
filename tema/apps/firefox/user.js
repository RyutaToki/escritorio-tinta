// Firefox en el escritorio Tinta: oscuro siempre y con los colores del sistema (lo instala al-entrar.sh).
user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);
user_pref("extensions.activeThemeID", "firefox-compact-dark@mozilla.org");
user_pref("ui.systemUsesDarkTheme", 1);
user_pref("layout.css.prefers-color-scheme.content-override", 0);
user_pref("browser.theme.content-theme", 0);
user_pref("browser.theme.toolbar-theme", 0);
// Ventana translúcida como Tatakai (opacidad .68): KWin (Better Blur DX) desenfoca lo que hay detrás.
user_pref("browser.tabs.allow_transparent_browser", true);
user_pref("widget.gtk.rounded-bottom-corners.enabled", true);
user_pref("browser.newtabpage.activity-stream.newtabWallpapers.enabled", false);
// Ahorro: vídeo decodificado por la gráfica (VA-API). La Radeon (Renoir) no decodifica AV1 por hardware, así que sin
// AV1 YouTube sirve VP9/H.264, que sí van por la GPU en vez de gastar procesador.
user_pref("media.ffmpeg.vaapi.enabled", true);
user_pref("media.hardware-video-decoding.enabled", true);
user_pref("media.av1.enabled", false);

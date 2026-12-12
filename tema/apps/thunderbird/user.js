// Thunderbird en el escritorio Tinta: oscuro y con userChrome.css (lo instala al-entrar.sh).
user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);
user_pref("extensions.activeThemeID", "thunderbird-compact-dark@mozilla.org");
user_pref("ui.systemUsesDarkTheme", 1);
user_pref("layout.css.prefers-color-scheme.content-override", 0);
user_pref("widget.gtk.rounded-bottom-corners.enabled", true);
// Ventana translúcida (cristal como Tatakai/Firefox): KWin desenfoca lo que hay detrás.
user_pref("widget.transparent-windows", true);

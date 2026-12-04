// Tinta · despedida al apagar. Al cargarse (lo hace `tinta-despedida`, cuando ventanas y widgets ya se han ido):
//   1. los paneles de plasmashell (el dock) se deshacen en polvo,
//   2. después, el fondo de pantalla,
// y todo se queda así (transparente sobre negro) hasta que Plasma termina. Descargar el efecto lo deshace.
"use strict";

const DOCK = { retraso: 0, duracion: effect.readConfig("DuracionDock", 1500) };
const FONDO = { retraso: effect.readConfig("RetrasoFondo", 1700), duracion: effect.readConfig("DuracionFondo", 2600) };

const shader = effect.addFragmentShader(Effect.MapTexture, "desintegrar.frag");

function deshacer(w, fase) {
    set({ window: w, delay: fase.retraso, duration: fase.duracion,
          animations: [{ type: Effect.ShaderUniform, uniform: "uProgreso", from: 0.0, to: 1.12, fragmentShader: shader }, // hasta 1,12: con 1,0 quedaban los últimos granos a medio borrar
                       { type: Effect.Opacity, curve: QEasingCurve.InOutSine, from: 1.0, to: 0.0 }] });
}

for (const w of effects.stackingOrder) {
    if (!w.visible || String(w.windowClass).indexOf("plasmashell") !== 0) continue;
    if (w.desktopWindow) deshacer(w, FONDO);
    else if (w.dock) deshacer(w, DOCK);
}

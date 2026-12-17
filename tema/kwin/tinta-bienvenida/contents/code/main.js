// Tinta · bienvenida al iniciar sesión: lo contrario de «tinta-apagado». Cuando plasmashell abre sus ventanas,
//   1. el fondo de pantalla (con el reloj y los demás widgets del escritorio, que van en esa ventana) se forma desde
//      el polvo: los granos vuelven con el viento y se asientan,
//   2. después, el Riel (los paneles).
// Solo actúa durante el primer minuto desde que se carga, es decir, al empezar la sesión (KWin lo carga al arrancar);
// si plasmashell se reinicia más tarde, sus ventanas aparecen sin más.
// Probarlo sin salir de la sesión: cargar el efecto (qdbus6 org.kde.KWin /Effects …loadEffect tinta-bienvenida) y
// reiniciar plasmashell antes de un minuto.
"use strict";

const VENTANA = effect.readConfig("Ventana", 60000);   // ms desde que se carga en los que actúa
// El fondo espera medio segundo: que la imagen haya cargado antes de formarse
const FONDO = { retraso: effect.readConfig("RetrasoFondo", 500), duracion: effect.readConfig("DuracionFondo", 2600) };
const DOCK = { retraso: effect.readConfig("RetrasoDock", 1700), duracion: effect.readConfig("DuracionDock", 1500) };
const inicio = Date.now();
const shader = effect.addFragmentShader(Effect.MapTexture, "desintegrar.frag");

function formar(w, fase) {
    animate({ window: w, duration: fase.duracion,
              animations: [{ type: Effect.ShaderUniform, uniform: "uProgreso", from: 1.12, to: 0.0, fragmentShader: shader },
                           { type: Effect.Opacity, curve: QEasingCurve.InOutSine, from: 0.0, to: 1.0 }] });
}

// KWin no deja una animación «quieta al principio» durante su retraso: la espera es otra animación, de opacidad 0 a 0,
// y al acabar empieza a formarse. animationEnded no trae el id de la animación (llega 0), así que se busca por ventana.
const esperando = [];   // [ventana, fase]

function esperar(w, fase) {
    animate({ window: w, duration: Math.max(1, fase.retraso), animations: [{ type: Effect.Opacity, from: 0.0, to: 0.0 }] });
    esperando.push([w, fase]);
}

effect.animationEnded.connect(function (w) {
    const i = esperando.findIndex(function (e) { return e[0] === w; });
    if (i < 0) return;
    const fase = esperando[i][1];
    esperando.splice(i, 1);
    formar(w, fase);
});

effects.windowAdded.connect(function (w) {
    if (Date.now() - inicio > VENTANA) return;
    if (String(w.windowClass).indexOf("plasmashell") !== 0) return;
    if (w.desktopWindow) esperar(w, FONDO);
    else if (w.dock) esperar(w, DOCK);
});

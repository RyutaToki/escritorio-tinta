// Tinta · bienvenida al iniciar sesión: lo contrario de «tinta-apagado». Cuando plasmashell abre sus ventanas,
//   1. el fondo de pantalla (con el reloj y los demás widgets del escritorio, que van en esa ventana) se forma desde
//      el polvo: los granos vuelven con el viento y se asientan,
//   2. después, el Riel (los paneles).
// Solo actúa durante el primer minuto desde que se carga, es decir, al empezar la sesión (KWin lo carga al arrancar);
// si plasmashell se reinicia más tarde, sus ventanas aparecen sin más.
// Con inicio automático + bloqueo al entrar, todo eso pasa debajo de la pantalla de bloqueo: por eso, la primera vez que
// se desbloquea la sesión, el fondo y el Riel se vuelven a formar desde el polvo.
// Probarlo sin salir de la sesión: cargar el efecto (qdbus6 org.kde.KWin /Effects …loadEffect tinta-bienvenida) y
// reiniciar plasmashell antes de un minuto.
"use strict";

const VENTANA = effect.readConfig("Ventana", 60000);   // ms desde que se carga en los que actúa
// El fondo espera medio segundo: que la imagen haya cargado antes de formarse
const FONDO = { retraso: effect.readConfig("RetrasoFondo", 500), duracion: effect.readConfig("DuracionFondo", 2600) };
const DOCK = { retraso: effect.readConfig("RetrasoDock", 1700), duracion: effect.readConfig("DuracionDock", 1500) };
const inicio = Date.now();
const shader = effect.addFragmentShader(Effect.MapTexture, "desintegrar.frag");

const animaciones = [];   // [ventana, ids] de la animación en curso de cada ventana, para poder cancelarla

function apuntar(w, ids) {
    const i = animaciones.findIndex(function (e) { return e[0] === w; });
    if (i >= 0) animaciones.splice(i, 1);
    animaciones.push([w, ids]);
}

function formar(w, fase) {
    apuntar(w, animate({ window: w, duration: fase.duracion,
              animations: [{ type: Effect.ShaderUniform, uniform: "uProgreso", from: 1.12, to: 0.0, fragmentShader: shader },
                           { type: Effect.Opacity, curve: QEasingCurve.InOutSine, from: 0.0, to: 1.0 }] }));
}

// KWin no deja una animación «quieta al principio» durante su retraso: la espera es otra animación, de opacidad 0 a 0,
// y al acabar empieza a formarse. animationEnded no trae el id de la animación (llega 0), así que se busca por ventana.
const esperando = [];   // [ventana, fase]

function esperar(w, fase) {
    apuntar(w, animate({ window: w, duration: Math.max(1, fase.retraso), animations: [{ type: Effect.Opacity, from: 0.0, to: 0.0 }] }));
    esperando.push([w, fase]);
}

effect.animationEnded.connect(function (w) {
    const i = esperando.findIndex(function (e) { return e[0] === w; });
    if (i < 0) return;
    const fase = esperando[i][1];
    esperando.splice(i, 1);
    formar(w, fase);
});

const formadas = [];        // [ventana, fase] de plasmashell, para repetir la bienvenida al desbloquear
let bloqueoInicial = false;  // la sesión se bloqueó nada más empezar (LockOnStart)
let desbloqueada = false;    // solo la primera vez

effects.windowAdded.connect(function (w) {
    if (Date.now() - inicio > VENTANA) return;
    if (String(w.windowClass).indexOf("plasmashell") !== 0) return;
    const fase = w.desktopWindow ? FONDO : (w.dock ? DOCK : null);
    if (!fase) return;
    formadas.push([w, fase]);
    esperar(w, fase);
});

effects.windowDeleted.connect(function (w) {
    const i = formadas.findIndex(function (e) { return e[0] === w; });
    if (i >= 0) formadas.splice(i, 1);
    const a = animaciones.findIndex(function (e) { return e[0] === w; });
    if (a >= 0) animaciones.splice(a, 1);
});

effects.screenLockingChanged.connect(function (bloqueada) {
    if (bloqueada) {
        if (Date.now() - inicio <= VENTANA) bloqueoInicial = true;
        return;
    }
    if (!bloqueoInicial || desbloqueada || formadas.length === 0) return;
    desbloqueada = true;
    formadas.forEach(function (e) {
        // por si aún seguía formándose debajo del bloqueo
        const a = animaciones.findIndex(function (x) { return x[0] === e[0]; });
        if (a >= 0) { cancel(animaciones[a][1]); animaciones.splice(a, 1); }
        const p = esperando.findIndex(function (x) { return x[0] === e[0]; });
        if (p >= 0) esperando.splice(p, 1);
        esperar(e[0], e[1]);
    });
});

.pragma library
// Geometría pura del menú Anillo (sin Qt): se prueba con Node en tests/anillo.test.mjs.
// El anillo es el mismo que dibuja org.tinta.reloj (Esfera.qml) y las apps se colocan por fuera de él;
// la elegida queda a las 9 (180°). Valores sacados de la simulación aprobada.

var PASO = 19            // grados entre apps
var FUERA_FOCO = 20      // la elegida sale un poco más
var ESCALA_FOCO = 1.18

// Medidas en coordenadas de la pantalla (0,0 = su esquina de arriba a la izquierda): el mismo semicírculo que
// org.tinta.reloj (centro en el borde derecho, a media altura), con las apps por fuera.
function medidas(ancho, alto) {
    var diametro = 0.8178 * alto, radio = 0.46 * diametro
    return { cx: ancho, cy: alto / 2, radio: radio, radioApps: radio * 1.2307 }
}

// Dónde va la app k de la lista cuando el anillo está girado `giro` puestos y la elegida es `foco`
function puesto(k, giro, foco, m) {
    var d = (k - giro) * PASO, lejos = Math.abs(d), grados = 180 - d   // las siguientes por debajo (en pantalla la y crece hacia abajo)
    var r = m.radioApps + (k === foco ? FUERA_FOCO : 0), a = grados * Math.PI / 180
    return {
        x: m.cx + r * Math.cos(a), y: m.cy + r * Math.sin(a), grados: grados,
        opacidad: lejos > 88 ? 0 : lejos > 66 ? 0.35 : 1,
        escala: k === foco ? ESCALA_FOCO : Math.max(0.7, 1 - lejos / 260)
    }
}

function mover(foco, n, paso) { return n <= 0 ? 0 : Math.max(0, Math.min(n - 1, foco + paso)) }

// Rueda: angleDelta.y llega en múltiplos de 120 (ratón) o en trocitos (touchpad); se acumula hasta un paso.
// Hacia abajo (delta negativo) avanza en la lista.
function rodar(acumulado, delta) {
    var total = acumulado + delta, pasos = Math.trunc(total / 120)
    return { acumulado: total - pasos * 120, pasos: pasos === 0 ? 0 : -pasos }
}

function ciclo(i, n, paso) { return n <= 0 ? 0 : ((i + paso) % n + n) % n }

// ── Reloj en el anillo (las mismas reglas que org.tinta.reloj/Reloj.js: medio anillo de 12 horas, de arriba abajo) ──
var DIAS = ["DOM", "LUN", "MAR", "MIÉ", "JUE", "VIE", "SÁB"]
var MESES = ["ENE", "FEB", "MAR", "ABR", "MAY", "JUN", "JUL", "AGO", "SEP", "OCT", "NOV", "DIC"]
function fraccion12(h, m) { return ((h % 12) + m / 60) / 12 }
function encendida(i, fraccion) { return i / 12 <= fraccion + 1e-9 }
// Dónde va el punto de la hora (0 = arriba, 1 = abajo): avanza de marca en marca; en la última hora espera abajo
function posHora(h, m) { return Math.min(((h % 12) + m / 60) / 11, 1) }
// Punto del anillo para una posición 0…1 de su mitad izquierda
function anguloReloj(fr) { return -Math.PI / 2 - fr * Math.PI }   // medio círculo exacto (como en Reloj.js)
function puntoReloj(fr, m) {
    var a = anguloReloj(fr)
    return { x: m.cx + m.radio * Math.cos(a), y: m.cy + m.radio * Math.sin(a) }
}
function fechaReloj(d) { return DIAS[d.getDay()] + " · " + d.getDate() + " " + MESES[d.getMonth()] }
function horaReloj(d) { return { hh: ("0" + d.getHours()).slice(-2), mm: ("0" + d.getMinutes()).slice(-2) } }

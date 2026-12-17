.pragma library
// Lógica pura del Alt+Tab en abanico (sin Qt): se prueba con Node en tests/abanico.test.mjs.
// Mismo anillo y mismos puestos que el menú Anillo (plasmoides/org.tinta.anillo/contents/ui/Anillo.js): el semicírculo
// del reloj lateral, con las ventanas por fuera y la elegida a las 9.

var PASO = 19
var FUERA_FOCO = 20
var ESCALA_FOCO = 1.18

function medidas(ancho, alto) {
    var diametro = 0.8178 * alto, radio = 0.46 * diametro
    return { cx: ancho, cy: alto / 2, radio: radio, radioApps: radio * 1.2307 }
}

// Dónde va la ventana k cuando la elegida es `foco` (el abanico gira para dejarla siempre a las 9)
function puesto(k, foco, m) {
    var d = (k - foco) * PASO, lejos = Math.abs(d), grados = 180 - d
    var r = m.radioApps + (k === foco ? FUERA_FOCO : 0), a = grados * Math.PI / 180
    return {
        x: m.cx + r * Math.cos(a), y: m.cy + r * Math.sin(a), grados: grados,
        opacidad: lejos > 88 ? 0 : lejos > 66 ? 0.35 : 1,
        escala: k === foco ? ESCALA_FOCO : Math.max(0.7, 1 - lejos / 260)
    }
}

// Caja de la miniatura grande de la ventana elegida: a la izquierda del abanico, centrada en vertical, como mucho
// el 70 % del alto, con la proporción de la ventana (anchoV × altoV)
function vista(ancho, alto, anchoV, altoV, m) {
    var margen = 0.06 * ancho
    var maxAncho = (m.cx - m.radioApps - 80) - 2 * margen, maxAlto = 0.7 * alto
    var prop = anchoV > 0 && altoV > 0 ? anchoV / altoV : 16 / 9
    var w = Math.min(maxAncho, maxAlto * prop), h = w / prop
    return { x: margen + (maxAncho - w) / 2, y: (alto - h) / 2, ancho: w, alto: h }
}

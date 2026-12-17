.pragma library
// Lógica pura del anillo de la pantalla de bloqueo (sin Qt): se prueba con Node en tests/bloqueo.test.mjs.
// Es el reloj lateral de Tinta entero: una vuelta completa de 12 horas, con las 12 arriba.

function fraccion(h, m) { return ((h % 12) + m / 60) / 12 }
function encendida(i, fr) { return i / 12 <= fr + 1e-9 }
// Ángulo (radianes, y hacia abajo como en Canvas) de una posición 0…1 de la vuelta, en sentido horario
function angulo(fr) { return -Math.PI / 2 + fr * 2 * Math.PI }
// Centrado en la pantalla; el radio sale del lado corto para que quepa también en vertical
function medidas(ancho, alto) {
    var lado = Math.min(ancho, alto)
    return { cx: ancho / 2, cy: alto / 2, radio: 0.31 * lado }
}
function hora(d) { return { hh: ("0" + d.getHours()).slice(-2), mm: ("0" + d.getMinutes()).slice(-2) } }
// En español a mano: el proceso del bloqueo no siempre tiene el idioma del usuario (salía «THU · 17 DEC»)
var DIAS = ["DOM", "LUN", "MAR", "MIÉ", "JUE", "VIE", "SÁB"]
var MESES = ["ENE", "FEB", "MAR", "ABR", "MAY", "JUN", "JUL", "AGO", "SEP", "OCT", "NOV", "DIC"]
function fecha(d) { return DIAS[d.getDay()] + " · " + d.getDate() + " " + MESES[d.getMonth()] }

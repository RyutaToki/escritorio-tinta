.pragma library
// Lógica pura del reloj lateral (sin Qt): se prueba con Node en tests/reloj.test.mjs.

var DIAS = ["DOM", "LUN", "MAR", "MIÉ", "JUE", "VIE", "SÁB"]
var MESES = ["ENE", "FEB", "MAR", "ABR", "MAY", "JUN", "JUL", "AGO", "SEP", "OCT", "NOV", "DIC"]

// Cuánto llevamos de la vuelta de 12 horas (0 a las 12 y a las 0; 0,5 a las 6 y a las 18)
function fraccion12(h, m) { return ((h % 12) + m / 60) / 12 }

// La marca i (0…11, una por hora; la 0 son las 12) se enciende si esa hora ya ha pasado
function encendida(i, fraccion) { return i / 12 <= fraccion + 1e-9 }

function fechaReloj(d) { return DIAS[d.getDay()] + " · " + d.getDate() + " " + MESES[d.getMonth()] }

// Dónde va cada marca en el medio anillo (0 = arriba, 1 = abajo): 12 marcas repartidas sin hueco
function posMarca(i) { return i / 11 }

// Dónde va el punto: avanza de marca en marca con la hora; en la última hora (las 11) espera abajo
function posicion(h, m) { return Math.min(((h % 12) + m / 60) / 11, 1) }

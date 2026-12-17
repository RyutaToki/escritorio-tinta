.pragma library
// Lógica pura del aviso de Tinta en el anillo (sin Qt): se prueba con Node en tests/osd.test.mjs.

// Cuánto se llena el arco (0…1); con sobreamplificación (valor > máximo) llega al final
function fraccion(valor, maximo) {
    var v = Number(valor), m = Number(maximo)
    if (!(m > 0) || !(v > 0)) return 0
    return Math.min(1, v / m)
}

// Qué es el aviso, sacado del icono que manda Plasma
function etiqueta(icono) {
    var i = String(icono || "")
    if (i.indexOf("audio-volume") === 0) return i.indexOf("muted") >= 0 ? "SILENCIO" : "VOLUMEN"
    if (i.indexOf("microphone-sensitivity") === 0) return i.indexOf("muted") >= 0 ? "MICRO SILENCIADO" : "MICRÓFONO"
    if (i.indexOf("brightness") >= 0) return i.indexOf("keyboard") >= 0 ? "TECLADO" : "BRILLO"
    return ""
}

// Lo que se lee en grande: el número redondeado, o el texto de Plasma si el aviso no lleva valor
function texto(valor, conValor, adicional) {
    if (conValor) return String(Math.round(Number(valor) || 0))
    return valor !== undefined && valor !== null && String(valor) !== "" ? String(valor) : String(adicional || "")
}

// El mismo semicírculo que org.tinta.reloj (Reloj.js): centro en el borde derecho, a media altura
function medidas(ancho, alto) {
    var diametro = 0.8178 * alto
    return { cx: ancho, cy: alto / 2, radio: 0.46 * diametro, diametro: diametro }
}
function angulo(fr) { return -Math.PI / 2 - fr * Math.PI }

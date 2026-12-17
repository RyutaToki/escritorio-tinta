.pragma library
// Lógica pura del aviso de Tinta (sin Qt): se prueba con Node en tests/osd.test.mjs.

// Cuánto se llena la barra (0…1); con sobreamplificación (valor > máximo) llega al final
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

// Dónde va la cápsula (ancho × alto) en una pantalla: bajo el tiempo del reloj lateral, centrada con su hora
// (a 0,18 del alto desde el borde derecho) y sin salirse de la pantalla.
function sitio(pantallaAncho, pantallaAlto, ancho, alto) {
    var x = pantallaAncho - 0.18 * pantallaAlto - ancho / 2
    x = Math.max(16, Math.min(x, pantallaAncho - ancho - 16))
    var y = Math.min(0.7 * pantallaAlto, pantallaAlto - alto - 16)
    return { x: Math.round(x), y: Math.round(y) }
}

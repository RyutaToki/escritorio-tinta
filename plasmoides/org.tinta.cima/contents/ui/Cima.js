.pragma library
// Lógica pura del panel Cima (sin Qt): se prueba con Node en tests/cima.test.mjs.

var DIAS_CORTOS = ["dom", "lun", "mar", "mié", "jue", "vie", "sáb"]
var DIAS = ["domingo", "lunes", "martes", "miércoles", "jueves", "viernes", "sábado"]
var MESES_CORTOS = ["ene", "feb", "mar", "abr", "may", "jun", "jul", "ago", "sep", "oct", "nov", "dic"]
var MESES = ["Enero", "Febrero", "Marzo", "Abril", "Mayo", "Junio", "Julio", "Agosto", "Septiembre",
             "Octubre", "Noviembre", "Diciembre"]

function textoIntervalo(min) {
    var h = Math.floor(min / 60), m = min % 60
    return "cada " + (h ? h + " h" : "") + (h && m ? " " : "") + (m ? m + " min" : "")
}

function pasoIntervalo(min, signo) {
    return Math.min(1440, Math.max(30, min + (signo < 0 ? -30 : 30)))
}

// 6 semanas × 7 días, empezando en lunes; los días de otros meses llevan fuera: true.
function semanasMes(anio, mes0) {
    var primero = new Date(anio, mes0, 1)
    var atras = (primero.getDay() + 6) % 7          // lunes = 0
    var semanas = []
    for (var s = 0; s < 6; s++) {
        var fila = []
        for (var d = 0; d < 7; d++) {
            var f = new Date(anio, mes0, 1 - atras + s * 7 + d)
            fila.push({ dia: f.getDate(), mes0: f.getMonth(), anio: f.getFullYear(), fuera: f.getMonth() !== mes0 })
        }
        semanas.push(fila)
    }
    return semanas
}

function claveDia(anio, mes0, dia) {
    return anio + "-" + ("0" + (mes0 + 1)).slice(-2) + "-" + ("0" + dia).slice(-2)
}

function copia(notas) {
    var n = {}
    for (var k in notas) n[k] = notas[k].slice()
    return n
}

function conNota(notas, clave, texto) {
    texto = (texto || "").trim()
    var n = copia(notas)
    if (!texto) return n
    n[clave] = (n[clave] || []).concat([texto])
    return n
}

function sinNota(notas, clave, indice) {
    var n = copia(notas)
    if (!n[clave]) return n
    n[clave].splice(indice, 1)
    if (!n[clave].length) delete n[clave]
    return n
}

function fechaCorta(d) { return DIAS_CORTOS[d.getDay()] + " " + d.getDate() + " " + MESES_CORTOS[d.getMonth()] }
function fechaLarga(d) { return DIAS[d.getDay()] + " " + d.getDate() + " " + MESES_CORTOS[d.getMonth()] }

function bytesLegibles(n) {
    if (typeof n !== "number" || !isFinite(n)) return "—"
    var u = ["B", "KB", "MB", "GB", "TB"], i = 0
    while (n >= 1024 && i < u.length - 1) { n /= 1024; i++ }
    var t = (i === 0 || n >= 100) ? String(Math.round(n)) : n.toFixed(1).replace(/\.0$/, "")
    return t.replace(".", ",") + " " + u[i]
}

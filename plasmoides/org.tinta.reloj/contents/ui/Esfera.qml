// Esfera del reloj lateral. Se pinta en capas apiladas en el mismo orden en que antes se pintaba un único Canvas
// (anillo → punto → horas → minutos → fecha), así que el resultado es el mismo; lo que cambia es que cada capa solo
// se repinta cuando cambia lo suyo. Las sombras del Canvas de Qt se calculan en la CPU y son caras (repintarlo todo
// costaba ~0,8 s de CPU en cada cambio de minuto); ahora cada minuto solo se repintan los minutos y el punto.
//   anillo (pista y marcas) y horas: cada hora · fecha: cada día · minutos y punto: cada minuto
import QtQuick
import "comun/Tema.js" as T
import "Reloj.js" as R

Item {
    id: esfera
    property date ahora: new Date()

    // Lo que dispara cada capa
    readonly property int hora: ahora.getHours()
    readonly property int minuto: ahora.getMinutes()
    readonly property string dia: R.fechaReloj(ahora)
    onHoraChanged: { anillo.requestPaint(); horas.requestPaint(); minutos.requestPaint() }   // minutos: su x depende de las horas
    onMinutoChanged: { punto.requestPaint(); minutos.requestPaint() }
    onDiaChanged: fecha.requestPaint()
    onWidthChanged: repintar(); onHeightChanged: repintar()
    function repintar() { anillo.requestPaint(); punto.requestPaint(); horas.requestPaint(); minutos.requestPaint(); fecha.requestPaint() }

    // Medidas sacadas de la maqueta aprobada (todo proporcional a la altura)
    readonly property real h: height
    readonly property real diametro: 0.8178 * h
    readonly property real radioAnillo: 0.46 * diametro
    readonly property real u: diametro / 100
    readonly property real cx: width - 0.0533 * h
    readonly property real cy: h / 2
    readonly property real xTexto: width + 0.3556 * h - diametro + 0.0711 * h
    readonly property int tam: Math.round(0.1333 * h)
    readonly property real base: cy + tam * 0.33
    readonly property string hh: ("0" + hora).slice(-2)
    readonly property string mm: ("0" + minuto).slice(-2)
    readonly property string fuenteHora: "600 " + tam + "px '" + T.reloj + "'"
    function punto12(r, fr) { var a = -Math.PI / 2 - Math.PI * fr; return Qt.point(cx + r * Math.cos(a), cy + r * Math.sin(a)) }
    readonly property point posPunto: punto12(radioAnillo, R.posicion(hora, minuto))
    // Sombra suave de los textos, para leerse sobre cualquier fondo
    function sombra(c) { c.shadowBlur = 0.03 * h; c.shadowColor = Qt.rgba(0, 0, 0, 0.6); c.shadowOffsetY = 0.005 * h }

    // ---------- Anillo: pista y 12 marcas, una por hora (las pasadas, en naranja con brillo) ----------
    Canvas {
        id: anillo
        anchors.fill: parent
        renderStrategy: Canvas.Cooperative
        onPaint: {
            var c = getContext("2d"), u = esfera.u, f = R.fraccion12(esfera.hora, 0)
            c.reset()
            c.lineWidth = 0.4 * u; c.strokeStyle = Qt.rgba(243 / 255, 239 / 255, 233 / 255, 0.2)
            c.beginPath(); c.arc(esfera.cx, esfera.cy, esfera.radioAnillo, 0, 2 * Math.PI); c.stroke()
            // repartidas de arriba (las 12) abajo (las 11) sin hueco: más largas cada 3 h
            c.lineCap = "round"
            for (var i = 0; i < 12; i++) {
                var larga = i % 3 === 0, on = R.encendida(i, f)
                var p1 = esfera.punto12(esfera.radioAnillo, R.posMarca(i))
                var p2 = esfera.punto12(esfera.radioAnillo - (larga ? 2.6 : 1.5) * u, R.posMarca(i))
                c.lineWidth = (larga ? 0.6 : 0.4) * u
                c.strokeStyle = on ? T.acento : Qt.rgba(243 / 255, 239 / 255, 233 / 255, 0.6)
                c.shadowBlur = on ? 1.2 * u : 0; c.shadowColor = T.acento
                c.beginPath(); c.moveTo(p1.x, p1.y); c.lineTo(p2.x, p2.y); c.stroke()
            }
        }
    }

    // ---------- Punto luminoso: el momento exacto (lienzo pequeño que se mueve con él) ----------
    Canvas {
        id: punto
        readonly property real m: Math.ceil(12 * esfera.u)          // radio del punto + brillo de sobra
        // en píxeles enteros; dentro, el punto va en su sitio exacto
        x: Math.floor(esfera.posPunto.x) - m; y: Math.floor(esfera.posPunto.y) - m
        width: 2 * m; height: 2 * m
        renderStrategy: Canvas.Cooperative
        onPaint: {
            var c = getContext("2d"), u = esfera.u
            c.reset()
            c.shadowBlur = 3 * u; c.shadowColor = T.acento; c.fillStyle = T.acento
            c.beginPath(); c.arc(esfera.posPunto.x - x, esfera.posPunto.y - y, 1.5 * u, 0, 2 * Math.PI); c.fill()
        }
    }

    // ---------- Horas en contorno crema ----------
    Canvas {
        id: horas
        anchors.fill: parent
        renderStrategy: Canvas.Cooperative
        onPaint: {
            var c = getContext("2d")
            c.reset()
            c.font = esfera.fuenteHora; c.textBaseline = "alphabetic"
            esfera.sombra(c)
            c.lineWidth = 0.0032 * esfera.h; c.strokeStyle = T.texto; c.lineJoin = "round"
            c.strokeText(esfera.hh + ":", esfera.xTexto, esfera.base)
        }
    }

    // ---------- Minutos en naranja ----------
    Canvas {
        id: minutos
        anchors.fill: parent
        renderStrategy: Canvas.Cooperative
        onPaint: {
            var c = getContext("2d")
            c.reset()
            c.font = esfera.fuenteHora; c.textBaseline = "alphabetic"
            esfera.sombra(c)
            c.fillStyle = T.acento
            c.fillText(esfera.mm, esfera.xTexto + c.measureText(esfera.hh + ":").width, esfera.base)
        }
    }

    // ---------- Fecha espaciada (letra a letra: el Canvas de Qt no tiene letterSpacing) ----------
    Canvas {
        id: fecha
        anchors.fill: parent
        renderStrategy: Canvas.Cooperative
        onPaint: {
            var c = getContext("2d"), h = esfera.h
            c.reset()
            esfera.sombra(c)
            var ft = Math.round(0.0249 * h), esp = ft * 0.35, fx = esfera.xTexto + 0.004 * h
            c.font = ft + "px '" + T.fuente + "'"; c.fillStyle = T.suave
            var texto = esfera.dia
            for (var k = 0; k < texto.length; k++) {
                c.fillText(texto[k], fx, esfera.base + esfera.tam * 0.2 + ft * 1.6)
                fx += c.measureText(texto[k]).width + esp
            }
        }
    }
}

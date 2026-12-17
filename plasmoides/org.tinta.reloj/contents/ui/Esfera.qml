// Esfera del reloj lateral. Se pinta en capas apiladas en el mismo orden en que antes se pintaba un único Canvas
// (anillo → punto → horas → minutos → fecha), así que el resultado es el mismo; lo que cambia es que cada capa solo
// se repinta cuando cambia lo suyo. Las sombras del Canvas de Qt se calculan en la CPU y son caras (repintarlo todo
// costaba ~0,8 s de CPU en cada cambio de minuto); ahora cada minuto solo se repintan los minutos y el punto.
//   anillo (pista y marcas) y horas: cada hora · fecha: cada día · minutos y punto: cada minuto
import QtQuick
import QtQuick.Effects
import org.kde.kirigami as Kirigami
import "comun/Tema.js" as T
import "Reloj.js" as R

Item {
    id: esfera
    property date ahora: new Date()
    property var tiempo: ({})          // {temp, icono, texto} de tinta-tiempo (main.qml), o vacío

    // Lo que dispara cada capa
    readonly property int hora: ahora.getHours()
    readonly property int minuto: ahora.getMinutes()
    readonly property string dia: R.fechaReloj(ahora)
    onHoraChanged: { anillo.requestPaint(); horas.requestPaint(); minutos.requestPaint() }   // minutos: su x depende de las horas
    onMinutoChanged: { punto.requestPaint(); progreso.requestPaint(); minutos.requestPaint() }
    onDiaChanged: fecha.requestPaint()
    onWidthChanged: repintar(); onHeightChanged: repintar()
    function repintar() { anillo.requestPaint(); progreso.requestPaint(); punto.requestPaint(); horas.requestPaint(); minutos.requestPaint(); fecha.requestPaint() }

    // Semicírculo que sale del borde derecho de la pantalla: esta esfera mide lo que el alto de la pantalla y su borde
    // derecho es el de la pantalla (ver main.qml), así que el centro está en (width, h/2). Proporciones de la maqueta.
    readonly property real h: height
    readonly property var med: R.medidas(width, h)
    readonly property real diametro: med.diametro
    readonly property real radioAnillo: med.radio
    readonly property real u: diametro / 100
    readonly property real cx: med.cx
    readonly property real cy: med.cy
    readonly property real xTexto: cx - 0.33 * h          // la hora cabe entera antes del borde
    readonly property int tam: Math.round(0.112 * h)
    readonly property real base: cy + tam * 0.33
    readonly property string hh: ("0" + hora).slice(-2)
    readonly property string mm: ("0" + minuto).slice(-2)
    readonly property string fuenteHora: "600 " + tam + "px '" + T.reloj + "'"
    function punto12(r, fr) { var a = R.angulo(fr); return Qt.point(cx + r * Math.cos(a), cy + r * Math.sin(a)) }
    readonly property point posPunto: punto12(radioAnillo, R.posicion(hora, minuto))
    // Sombra suave de los textos, para leerse sobre cualquier fondo
    function sombra(c) { c.shadowBlur = 0.03 * h; c.shadowColor = Qt.rgba(0, 0, 0, 0.6); c.shadowOffsetY = 0.005 * h }

    // ---------- Anillo: pista, cuartos de hora y 12 horas (se repinta cada hora) ----------
    Canvas {
        id: anillo
        anchors.fill: parent
        renderStrategy: Canvas.Cooperative
        onPaint: {
            var c = getContext("2d"), u = esfera.u, r = esfera.radioAnillo
            var crema = function (a) { return Qt.rgba(243 / 255, 239 / 255, 233 / 255, a) }
            c.reset()
            // pista: fina y tenue, de punta a punta del semicírculo
            c.lineWidth = 0.35 * u; c.strokeStyle = crema(0.18)
            c.beginPath(); c.arc(esfera.cx, esfera.cy, r, R.angulo(1), R.angulo(0)); c.stroke()
            // cuartos de hora: puntitos por dentro
            c.fillStyle = crema(0.28)
            for (var q = 0; q <= 44; q++) {
                if (q % 4 === 0) continue
                var pq = esfera.punto12(r - 1.6 * u, q / 44)
                c.beginPath(); c.arc(pq.x, pq.y, 0.22 * u, 0, 2 * Math.PI); c.fill()
            }
            // horas: rayitas finas hacia dentro, más largas cada 3 h; las pasadas, crema más viva
            c.lineCap = "round"
            var f = R.fraccion12(esfera.hora, 0)
            for (var i = 0; i < 12; i++) {
                var larga = i % 3 === 0
                var p1 = esfera.punto12(r - 1.1 * u, R.posMarca(i))
                var p2 = esfera.punto12(r - (larga ? 4.2 : 2.6) * u, R.posMarca(i))
                c.lineWidth = (larga ? 0.55 : 0.35) * u
                c.strokeStyle = crema(R.encendida(i, f) ? 0.9 : 0.45)
                c.beginPath(); c.moveTo(p1.x, p1.y); c.lineTo(p2.x, p2.y); c.stroke()
            }
        }
    }

    // ---------- Lo que va de vuelta: arco naranja con brillo de las 12 a la hora actual (cada minuto) ----------
    Canvas {
        id: progreso
        anchors.fill: parent
        renderStrategy: Canvas.Cooperative
        onPaint: {
            var c = getContext("2d"), u = esfera.u, r = esfera.radioAnillo
            var a0 = R.angulo(0), a1 = R.angulo(R.posicion(esfera.hora, esfera.minuto))
            c.reset()
            if (a1 >= a0) return
            c.lineCap = "round"
            c.lineWidth = 2.2 * u; c.strokeStyle = Qt.rgba(226 / 255, 88 / 255, 44 / 255, 0.22)   // brillo sin sombras (baratas)
            c.beginPath(); c.arc(esfera.cx, esfera.cy, r, a1, a0); c.stroke()
            c.lineWidth = 0.55 * u; c.strokeStyle = T.acento
            c.beginPath(); c.arc(esfera.cx, esfera.cy, r, a1, a0); c.stroke()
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

    // ---------- El tiempo: bajo la fecha, con su mismo estilo (icono simbólico, «7° · LLUVIA») ----------
    Row {
        id: lineaTiempo
        readonly property real ft: Math.round(0.0249 * esfera.h)
        visible: esfera.tiempo && esfera.tiempo.temp !== undefined
        x: esfera.xTexto + 0.004 * esfera.h
        y: esfera.base + esfera.tam * 0.2 + ft * 1.6 + ft * 0.85
        spacing: ft * 0.5
        layer.enabled: true
        layer.effect: MultiEffect { shadowEnabled: true; shadowColor: Qt.rgba(0, 0, 0, 0.6); shadowBlur: 0.6; shadowVerticalOffset: 0.005 * esfera.h }
        Kirigami.Icon {
            anchors.verticalCenter: parent.verticalCenter
            width: lineaTiempo.ft * 1.35; height: width
            source: (esfera.tiempo.icono || "weather-clouds") + "-symbolic"
            isMask: true; color: T.suave
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: esfera.tiempo.temp + "° · " + String(esfera.tiempo.texto || "").toUpperCase()
            color: T.suave
            font.family: T.fuente; font.pixelSize: lineaTiempo.ft; font.letterSpacing: lineaTiempo.ft * 0.35
        }
    }
}

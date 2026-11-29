// Estela naranja que recorre el trazo del icono (la carpeta, el globo…) mientras la app arranca.
// El trazo se muestrea una vez con Path.pointAtPercent y se pinta en un Canvas: una cola que se desvanece
// detrás de una cabeza brillante, dando vueltas hasta que aparece la ventana; al acabar, se funde.
import QtQuick
import "comun/Tema.js" as T

Item {
    id: estela
    property string trazo: ""            // datos de ruta SVG en el lienzo 48×48 del icono
    property bool activa: false
    property real fase: 0                 // 0→1 una vuelta
    property real cola: 0.38              // fracción del recorrido que ocupa la estela
    property var puntos: []
    opacity: 0
    visible: opacity > 0

    states: State { name: "on"; when: estela.activa; PropertyChanges { target: estela; opacity: 1 } }
    transitions: Transition { NumberAnimation { property: "opacity"; duration: estela.activa ? 120 : 420; easing.type: Easing.OutCubic } }

    NumberAnimation on fase { from: 0; to: 1; duration: 1150; loops: Animation.Infinite; running: estela.visible }
    onFaseChanged: lienzo.requestPaint()

    Path { id: ruta; PathSvg { id: svg } }
    function muestrear() {
        svg.path = trazo
        var n = 220, p = []
        for (var i = 0; i < n; i++) { var q = ruta.pointAtPercent(i / n); p.push(Qt.point(q.x, q.y)) }
        puntos = p
    }
    onTrazoChanged: muestrear()
    Component.onCompleted: muestrear()

    Canvas {
        id: lienzo
        anchors.fill: parent
        renderStrategy: Canvas.Cooperative
        onPaint: {
            var c = getContext("2d"); c.reset()
            var p = estela.puntos, n = p.length; if (n < 2) return
            var k = width / 48
            var cabeza = Math.floor(estela.fase * n), largo = Math.floor(estela.cola * n)
            c.lineCap = "round"; c.lineJoin = "round"
            c.shadowColor = T.acento; c.shadowBlur = 6 * k
            for (var j = largo; j > 0; j--) {
                var a = p[(cabeza - j + n) % n], b = p[(cabeza - j + 1 + n) % n]
                if (Math.abs(a.x - b.x) + Math.abs(a.y - b.y) > 4) continue   // salto entre partes del dibujo
                var f = 1 - j / largo                                          // 0 al final de la cola, 1 en la cabeza
                c.strokeStyle = Qt.rgba(0.886, 0.345, 0.173, f * f)
                c.lineWidth = (1.5 + 1.9 * f) * k
                c.beginPath(); c.moveTo(a.x * k, a.y * k); c.lineTo(b.x * k, b.y * k); c.stroke()
            }
            var h = p[cabeza % n]
            c.shadowBlur = 10 * k; c.fillStyle = "#ffd2bd"
            c.beginPath(); c.arc(h.x * k, h.y * k, 1.9 * k, 0, Math.PI * 2); c.fill()
        }
    }
}

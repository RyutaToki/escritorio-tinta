// Reloj lateral de Tinta: un gran anillo que asoma por el borde derecho. Su mitad visible son 12 horas (de arriba abajo,
// empezando en las 12, sin AM/PM); las marcas de las horas pasadas se encienden en naranja y un punto luminoso marca el momento.
// Dentro, la hora: horas en contorno crema, minutos en naranja, y la fecha espaciada.
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import "comun"
import "comun/Tema.js" as T
import "Reloj.js" as R

PlasmoidItem {
    id: root
    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    fullRepresentation: Item {
        id: caja
        Layout.minimumWidth: 300; Layout.minimumHeight: 600
        property date ahora: new Date()
        Timer { interval: T.portatil ? 20000 : 5000; running: true; repeat: true
            onTriggered: { var d = new Date(); if (d.getMinutes() !== caja.ahora.getMinutes()) { caja.ahora = d; lienzo.requestPaint() } } }

        Canvas {
            id: lienzo
            anchors.fill: parent
            renderStrategy: Canvas.Cooperative
            onWidthChanged: requestPaint(); onHeightChanged: requestPaint()
            onPaint: {
                var c = getContext("2d"), w = width, h = height
                c.reset()
                // Medidas sacadas de la maqueta aprobada (todo proporcional a la altura)
                var D = 0.8178 * h, Rr = 0.46 * D, u = D / 100
                var cx = w - 0.0533 * h, cy = h / 2
                var ahora = caja.ahora
                var f = R.fraccion12(ahora.getHours(), ahora.getMinutes())
                function punto(r, fr) { var a = -Math.PI / 2 - Math.PI * fr; return [cx + r * Math.cos(a), cy + r * Math.sin(a)] }

                // Pista del anillo
                c.lineWidth = 0.4 * u; c.strokeStyle = Qt.rgba(243 / 255, 239 / 255, 233 / 255, 0.2)
                c.beginPath(); c.arc(cx, cy, Rr, 0, 2 * Math.PI); c.stroke()
                // 12 marcas, una por hora, repartidas de arriba (las 12) abajo (las 11) sin hueco: más largas cada 3 h; las pasadas, en naranja
                c.lineCap = "round"
                for (var i = 0; i < 12; i++) {
                    var larga = i % 3 === 0, on = R.encendida(i, f)
                    var p1 = punto(Rr, R.posMarca(i)), p2 = punto(Rr - (larga ? 2.6 : 1.5) * u, R.posMarca(i))
                    c.lineWidth = (larga ? 0.6 : 0.4) * u
                    c.strokeStyle = on ? T.acento : Qt.rgba(243 / 255, 239 / 255, 233 / 255, 0.6)
                    c.shadowBlur = on ? 1.2 * u : 0; c.shadowColor = T.acento
                    c.beginPath(); c.moveTo(p1[0], p1[1]); c.lineTo(p2[0], p2[1]); c.stroke()
                }
                // Punto luminoso: el momento exacto
                var p = punto(Rr, R.posicion(ahora.getHours(), ahora.getMinutes()))
                c.shadowBlur = 3 * u; c.shadowColor = T.acento; c.fillStyle = T.acento
                c.beginPath(); c.arc(p[0], p[1], 1.5 * u, 0, 2 * Math.PI); c.fill()

                // Hora y fecha, con sombra suave para leerse sobre cualquier fondo
                var x = w + 0.3556 * h - D + 0.0711 * h
                var tam = Math.round(0.1333 * h)
                var hh = ("0" + ahora.getHours()).slice(-2), mm = ("0" + ahora.getMinutes()).slice(-2)
                c.font = "600 " + tam + "px '" + T.reloj + "'"
                c.textBaseline = "alphabetic"
                var base = cy + tam * 0.33
                c.shadowBlur = 0.03 * h; c.shadowColor = Qt.rgba(0, 0, 0, 0.6); c.shadowOffsetY = 0.005 * h
                c.lineWidth = 0.0032 * h; c.strokeStyle = T.texto; c.lineJoin = "round"
                c.strokeText(hh + ":", x, base)
                var anchoH = c.measureText(hh + ":").width
                c.fillStyle = T.acento
                c.fillText(mm, x + anchoH, base)
                // Fecha espaciada (letra a letra: el Canvas de Qt no tiene letterSpacing)
                var ft = Math.round(0.0249 * h), esp = ft * 0.35, fx = x + 0.004 * h
                c.font = ft + "px '" + T.fuente + "'"; c.fillStyle = T.suave
                var texto = R.fechaReloj(ahora)
                for (var k = 0; k < texto.length; k++) {
                    c.fillText(texto[k], fx, base + tam * 0.2 + ft * 1.6)
                    fx += c.measureText(texto[k]).width + esp
                }
            }
        }
    }
    // Al apagar, cuando ya se han cerrado las ventanas, el reloj se deshace en polvo (ver comun/Polvo.qml).
    Polvo { objetivo: root.fullRepresentationItem; retraso: 0 }
}

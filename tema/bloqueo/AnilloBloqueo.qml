// Reloj de la pantalla de bloqueo de Tinta: el anillo del reloj lateral, entero y en el centro. Una vuelta son 12 horas
// (las 12 arriba): pista fina, arco naranja desde las 12 hasta ahora, marcas de las horas pasadas encendidas, puntitos
// de los cuartos y un punto luminoso en la hora. Dentro, la hora (horas en contorno crema, minutos en naranja) y la
// fecha; al pedir la contraseña la hora se aparta y el anillo enmarca el usuario y la contraseña.
// instalar-bloqueo.sh lo pone en lugar del Clock del bloqueo de Plasma (con id «clock»).
import QtQuick
import QtQuick.Effects
import "Tema.js" as T
import "Bloqueo.js" as B

Item {
    id: anillo
    property bool enUso: false          // se está pidiendo la contraseña
    property Item shadow: Item {}       // lo pide WallpaperFader; la sombra va dentro de cada capa
    property date ahora: new Date()
    readonly property var m: B.medidas(width, height)
    readonly property real u: m.radio / 50
    readonly property real fr: B.fraccion(ahora.getHours(), ahora.getMinutes())
    readonly property var hm: B.hora(ahora)
    onFrChanged: dial.requestPaint()
    onWidthChanged: dial.requestPaint(); onHeightChanged: dial.requestPaint()

    Timer { interval: 1000; running: true; repeat: true
        onTriggered: { var d = new Date(); if (d.getMinutes() !== anillo.ahora.getMinutes()) anillo.ahora = d } }

    function punto(r, f) { var a = B.angulo(f); return Qt.point(m.cx + r * Math.cos(a), m.cy + r * Math.sin(a)) }

    Canvas {
        id: dial
        anchors.fill: parent
        opacity: anillo.enUso ? 0.7 : 1
        Behavior on opacity { NumberAnimation { duration: 400; easing.type: Easing.InOutQuad } }
        onPaint: {
            var c = getContext("2d"), m = anillo.m, u = anillo.u, r = m.radio
            var crema = function (a) { return Qt.rgba(243 / 255, 239 / 255, 233 / 255, a) }
            c.reset(); c.lineCap = "round"
            // velo de tinta dentro del anillo: la hora y la contraseña se leen también sobre fondos claros
            var velo = c.createRadialGradient(m.cx, m.cy, 0, m.cx, m.cy, r * 1.08)
            velo.addColorStop(0, Qt.rgba(14 / 255, 13 / 255, 16 / 255, 0.5))
            velo.addColorStop(0.8, Qt.rgba(14 / 255, 13 / 255, 16 / 255, 0.32))
            velo.addColorStop(1, Qt.rgba(14 / 255, 13 / 255, 16 / 255, 0))
            c.fillStyle = velo
            c.beginPath(); c.arc(m.cx, m.cy, r * 1.08, 0, 2 * Math.PI); c.fill()
            c.shadowBlur = 1.2 * u; c.shadowColor = Qt.rgba(0, 0, 0, 0.55)
            // pista entera
            c.lineWidth = 0.35 * u; c.strokeStyle = crema(0.22)
            c.beginPath(); c.arc(m.cx, m.cy, r, 0, 2 * Math.PI); c.stroke()
            // cuartos de hora: puntitos por dentro
            c.fillStyle = crema(0.3)
            for (var q = 0; q < 48; q++) {
                if (q % 4 === 0) continue
                var pq = anillo.punto(r - 2.2 * u, q / 48)
                c.beginPath(); c.arc(pq.x, pq.y, 0.22 * u, 0, 2 * Math.PI); c.fill()
            }
            // horas: marcas hacia dentro, encendidas las pasadas
            for (var i = 0; i < 12; i++) {
                var on = B.encendida(i, anillo.fr), a = B.angulo(i / 12)
                var r1 = r - 1.2 * u, r2 = r - (i % 3 === 0 ? 5 : 3.4) * u
                c.lineWidth = (i % 3 === 0 ? 0.6 : 0.4) * u
                c.strokeStyle = on ? T.acento : crema(0.5)
                c.beginPath(); c.moveTo(m.cx + r1 * Math.cos(a), m.cy + r1 * Math.sin(a))
                c.lineTo(m.cx + r2 * Math.cos(a), m.cy + r2 * Math.sin(a)); c.stroke()
            }
            // arco naranja de las 12 a ahora
            if (anillo.fr > 0.001) {
                c.shadowBlur = 2 * u; c.shadowColor = T.acento
                c.lineWidth = 0.7 * u; c.strokeStyle = T.acento
                c.beginPath(); c.arc(m.cx, m.cy, r, B.angulo(0), B.angulo(anillo.fr)); c.stroke()
            }
            // punto luminoso en la hora
            var p = anillo.punto(r, anillo.fr)
            c.shadowBlur = 2.4 * u; c.shadowColor = T.acentoClaro; c.fillStyle = T.acento
            c.beginPath(); c.arc(p.x, p.y, 1.3 * u, 0, 2 * Math.PI); c.fill()
            c.shadowBlur = 0; c.fillStyle = T.texto
            c.beginPath(); c.arc(p.x, p.y, 0.5 * u, 0, 2 * Math.PI); c.fill()
        }
    }

    // Hora y fecha en el centro; con la contraseña a la vista se apartan (suben y se desvanecen)
    Column {
        id: hora
        anchors.horizontalCenter: parent.horizontalCenter
        y: anillo.m.cy - height / 2 - (anillo.enUso ? 6 * anillo.u : 0)
        opacity: anillo.enUso ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: 400; easing.type: Easing.InOutQuad } }
        Behavior on y { NumberAnimation { duration: 400; easing.type: Easing.InOutQuad } }
        spacing: 1.2 * anillo.u
        layer.enabled: true
        layer.effect: MultiEffect { shadowEnabled: true; shadowColor: Qt.rgba(0, 0, 0, 0.75); shadowBlur: 0.8 }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            Text {
                text: anillo.hm.hh + ":"; color: "transparent"
                style: Text.Outline; styleColor: T.texto
                font.family: T.reloj; font.weight: Font.DemiBold; font.pixelSize: 22 * anillo.u
            }
            Text {
                text: anillo.hm.mm; color: T.acento
                font.family: T.reloj; font.weight: Font.DemiBold; font.pixelSize: 22 * anillo.u
            }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: B.fecha(anillo.ahora)
            color: T.suave
            font.family: T.fuente; font.pixelSize: 3.4 * anillo.u; font.letterSpacing: 1.2 * anillo.u
        }
    }
}

// Aviso de Tinta (volumen, brillo, micro…): sustituye al de Plasma. plasmashell carga el tipo Osd del módulo
// org.kde.plasma.workspace.osd; tema/osd/instalar-osd.sh pone este delante solo para plasmashell (QML_IMPORT_PATH).
// Se dibuja sobre el anillo del reloj lateral (org.tinta.reloj), a la misma escala, encima de las ventanas y sin
// capturar clics: el arco se llena en naranja hasta el valor y dentro va una píldora con el número.
import QtQuick
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import "Tema.js" as T
import "Osd.js" as O

PlasmaCore.Dialog {
    id: root
    // Lo que rellena plasmashell
    property int timeout: 1800
    property var osdValue
    property int osdMaxValue: 100
    property string osdAdditionalText
    property string icon
    property bool showingProgress: false

    title: "tinta-osd"
    location: PlasmaCore.Types.Floating
    type: PlasmaCore.Dialog.Notification          // el tipo OSD lo centra KWin; así queda donde se le dice
    flags: Qt.WindowStaysOnTopHint | Qt.FramelessWindowHint | Qt.WindowDoesNotAcceptFocus
    outputOnly: true
    backgroundHints: PlasmaCore.Types.NoBackground
    hideOnWindowDeactivate: false

    // Pegado al borde derecho de su pantalla y a todo su alto, como la esfera del reloj
    x: lienzo.pantallaX + lienzo.pantallaAncho - lienzo.width
    y: lienzo.pantallaY

    readonly property real fr: showingProgress ? O.fraccion(osdValue, osdMaxValue) : 0
    readonly property string etiqueta: O.etiqueta(icon)

    onVisibleChanged: if (visible) { lienzo.opacity = 0; aparecer.restart() }

    mainItem: Item {
        id: lienzo
        readonly property real pantallaX: Screen.virtualX
        readonly property real pantallaY: Screen.virtualY
        readonly property real pantallaAncho: Screen.width > 0 ? Screen.width : 1920
        readonly property real alto: Screen.height > 0 ? Screen.height : 1080
        width: Math.ceil(0.42 * alto); height: alto
        readonly property var m: O.medidas(width, height)
        readonly property real u: m.diametro / 100
        NumberAnimation on opacity { id: aparecer; to: 1; duration: 160; easing.type: Easing.OutCubic; running: false }

        // El arco va deslizándose hacia el valor nuevo
        property real llenado: root.fr
        Behavior on llenado { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        onLlenadoChanged: arco.requestPaint()
        onWidthChanged: arco.requestPaint(); onHeightChanged: arco.requestPaint()

        Canvas {
            id: arco
            anchors.fill: parent
            visible: root.showingProgress
            onPaint: {
                var c = getContext("2d"), m = lienzo.m, u = lienzo.u
                c.reset(); c.lineCap = "round"
                // pista: todo el semicírculo, tenue pero visible también sobre una ventana
                c.lineWidth = 1.1 * u; c.strokeStyle = Qt.rgba(14 / 255, 13 / 255, 16 / 255, 0.55)
                c.beginPath(); c.arc(m.cx, m.cy, m.radio, O.angulo(1), O.angulo(0)); c.stroke()
                c.lineWidth = 0.45 * u; c.strokeStyle = Qt.rgba(243 / 255, 239 / 255, 233 / 255, 0.22)
                c.beginPath(); c.arc(m.cx, m.cy, m.radio, O.angulo(1), O.angulo(0)); c.stroke()
                if (lienzo.llenado <= 0.001) return
                // arco naranja con brillo, de las 12 hacia abajo por la izquierda
                c.shadowBlur = 2.2 * u; c.shadowColor = T.acento
                c.lineWidth = 1.1 * u; c.strokeStyle = T.acento
                c.beginPath(); c.arc(m.cx, m.cy, m.radio, O.angulo(lienzo.llenado), O.angulo(0)); c.stroke()
                // punta: punto crema
                var a = O.angulo(lienzo.llenado)
                c.shadowBlur = 1.6 * u; c.shadowColor = T.acentoClaro; c.fillStyle = T.texto
                c.beginPath(); c.arc(m.cx + m.radio * Math.cos(a), m.cy + m.radio * Math.sin(a), 0.9 * u, 0, 2 * Math.PI); c.fill()
            }
        }

        // Píldora dentro del anillo, bajo la fecha del reloj y alineada con su hora: icono, número (o texto) y qué es
        Rectangle {
            id: pildora
            x: lienzo.m.cx - 0.33 * lienzo.alto
            y: lienzo.m.cy + 0.15 * lienzo.alto
            width: fila.width + 2 * relleno; height: fila.height + 1.4 * relleno
            readonly property real relleno: 2.4 * lienzo.u
            radius: height / 2
            color: Qt.rgba(14 / 255, 13 / 255, 16 / 255, 0.78)
            border.width: 1; border.color: T.borde
            Row {
                id: fila
                anchors.centerIn: parent
                spacing: 1.6 * lienzo.u
                Kirigami.Icon {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 4.2 * lienzo.u; height: width
                    source: root.icon; color: T.texto; isMask: true
                    visible: root.icon !== ""
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    Text {
                        text: O.texto(root.osdValue, root.showingProgress, root.osdAdditionalText)
                        color: root.showingProgress ? T.acento : T.texto
                        font.family: T.reloj; font.weight: Font.DemiBold
                        font.pixelSize: (root.showingProgress ? 6.4 : 3.2) * lienzo.u
                        width: Math.min(implicitWidth, lienzo.m.radio * 0.9); elide: Text.ElideRight
                    }
                    Text {
                        text: root.etiqueta
                        visible: text !== "" && root.showingProgress   // con texto, el propio texto ya lo dice
                        color: T.suave
                        font.family: T.fuente; font.pixelSize: 1.35 * lienzo.u; font.letterSpacing: 0.45 * lienzo.u
                    }
                }
            }
        }
    }
}

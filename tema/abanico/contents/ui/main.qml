// Alt+Tab de Tinta, «Abanico»: el anillo del reloj lateral se enciende y las ventanas salen a lo largo de él, como las
// apps del menú Anillo; la elegida queda a las 9, más grande, con su nombre dentro del anillo, y a la izquierda se ve en
// directo. Cada Tab gira el abanico. Se elige en kwinrc ([TabBox] LayoutName=org.tinta.abanico; instalar-abanico.sh).
import QtQuick
import QtQuick.Effects
import org.kde.plasma.core as PlasmaCore
import org.kde.kwin as KWin
import org.kde.kirigami as Kirigami
import "Tema.js" as T
import "Abanico.js" as A

KWin.TabBoxSwitcher {
    id: tabBox

    Instantiator {
        active: tabBox.visible
        delegate: PlasmaCore.Dialog {
            id: ventana
            location: PlasmaCore.Types.Floating
            visible: true
            flags: Qt.ToolTip | Qt.X11BypassWindowManagerHint
            backgroundHints: PlasmaCore.Types.NoBackground
            x: tabBox.screenGeometry.x
            y: tabBox.screenGeometry.y

            mainItem: Item {
                id: escena
                width: tabBox.screenGeometry.width
                height: tabBox.screenGeometry.height
                readonly property var m: A.medidas(width, height)
                readonly property real s: height / 1080
                readonly property int foco: tabBox.currentIndex
                // La elegida se anuncia sola (Repeater.itemAt no se reevalúa cuando se crean los elementos)
                property var idElegida: ""
                property string tituloElegida: ""

                // Velo de tinta sobre el escritorio
                Rectangle {
                    anchors.fill: parent
                    color: Qt.rgba(14 / 255, 13 / 255, 16 / 255, 0.62)
                    MouseArea { anchors.fill: parent }   // que un clic fuera no atraviese
                }

                // Anillo: pista fina y el tramo de las 9 encendido, donde se elige
                Canvas {
                    id: anillo
                    anchors.fill: parent
                    onWidthChanged: requestPaint(); onHeightChanged: requestPaint()
                    onPaint: {
                        var c = getContext("2d"), m = escena.m, s = escena.s
                        c.reset(); c.lineCap = "round"
                        c.lineWidth = 2 * s; c.strokeStyle = Qt.rgba(243 / 255, 239 / 255, 233 / 255, 0.22)
                        c.beginPath(); c.arc(m.cx, m.cy, m.radio, Math.PI / 2, 3 * Math.PI / 2); c.stroke()
                        c.shadowBlur = 14 * s; c.shadowColor = T.acento
                        c.lineWidth = 4 * s; c.strokeStyle = T.acento
                        var med = A.PASO / 2 * Math.PI / 180
                        c.beginPath(); c.arc(m.cx, m.cy, m.radio, Math.PI - med, Math.PI + med); c.stroke()
                    }
                }

                // La ventana elegida, en directo y grande
                Item {
                    id: vista
                    readonly property var caja: A.vista(escena.width, escena.height,
                        miniatura.implicitWidth, miniatura.implicitHeight, escena.m)
                    x: caja.x; y: caja.y; width: caja.ancho; height: caja.alto
                    visible: lista.count > 0
                    Rectangle {   // marco de cristal oscuro
                        anchors.fill: parent; anchors.margins: -10 * escena.s
                        radius: T.radio * escena.s; color: Qt.rgba(14 / 255, 13 / 255, 16 / 255, 0.55)
                        border.width: 1; border.color: T.borde
                    }
                    KWin.WindowThumbnail {
                        id: miniatura
                        anchors.fill: parent
                        wId: escena.idElegida
                        layer.enabled: true
                        layer.effect: MultiEffect { shadowEnabled: true; shadowColor: Qt.rgba(0, 0, 0, 0.7); shadowBlur: 1 }
                    }
                }

                // Las ventanas a lo largo del anillo
                Repeater {
                    id: lista
                    model: tabBox.model
                    delegate: Item {
                        id: b
                        required property int index
                        required property var model
                        readonly property var idVentana: model.windowId
                        readonly property string titulo: model.caption
                        readonly property bool esFoco: index === escena.foco
                        function anunciar() { if (esFoco) { escena.idElegida = idVentana; escena.tituloElegida = titulo } }
                        onEsFocoChanged: anunciar(); onTituloChanged: anunciar()
                        Component.onCompleted: anunciar()
                        readonly property var p: A.puesto(index, escena.foco, escena.m)
                        width: 58 * escena.s; height: width
                        x: p.x - width / 2; y: p.y - height / 2
                        scale: p.escala; opacity: p.opacidad
                        visible: opacity > 0.01
                        Behavior on x { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                        Behavior on y { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                        Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                        Behavior on opacity { NumberAnimation { duration: 180 } }
                        Rectangle {   // baldosa como las del Riel; la elegida con aro naranja
                            anchors.fill: parent; radius: T.radioDock * escena.s * 0.6
                            color: Qt.rgba(14 / 255, 13 / 255, 16 / 255, 0.75)
                            border.width: b.esFoco ? 2 : 1; border.color: b.esFoco ? T.acento : T.borde
                        }
                        Kirigami.Icon {
                            anchors.centerIn: parent
                            width: parent.width * 0.72; height: width
                            source: b.model.icon
                        }
                        MouseArea { anchors.fill: parent; onClicked: tabBox.model.activate(b.index) }
                    }
                }

                // Nombre de la elegida, dentro del anillo a la altura de las 9
                Column {
                    x: escena.m.cx - escena.m.radio + 34 * escena.s
                    anchors.verticalCenter: parent.verticalCenter
                    width: escena.m.radio - 60 * escena.s
                    spacing: 6 * escena.s
                    Text {
                        width: parent.width
                        text: lista.count > 0 ? escena.tituloElegida : "No hay ventanas abiertas"
                        color: T.texto; font.family: T.reloj; font.weight: Font.DemiBold
                        font.pixelSize: 30 * escena.s
                        wrapMode: Text.Wrap; maximumLineCount: 3; elide: Text.ElideRight
                    }
                    Text {
                        visible: lista.count > 1
                        text: (escena.foco + 1) + " de " + lista.count
                        color: T.acentoClaro; font.family: T.fuente; font.pixelSize: 15 * escena.s
                        font.letterSpacing: 3 * escena.s
                    }
                }
            }

            onSceneGraphError: () => {}   // como en los de KWin: que un reinicio de la gráfica no lo tumbe
        }
    }
}

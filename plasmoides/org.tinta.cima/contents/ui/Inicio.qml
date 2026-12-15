// Sección Inicio de Cima: calendario del mes con las notas de Tinta (las notificaciones están en el panel Avisos).
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import "comun"
import "comun/Tema.js" as T
import "Cima.js" as C

Item {
    id: ini
    property var cima

    // ---------- Notas (tinta-notas, ~/.local/share/escritorio-tinta/notas.json) ----------
    property var notas: ({})
    function leerNotas() { if (ini.cima) ini.cima.orden("tinta-notas") }
    function guardar(n) {
        ini.notas = n
        ini.cima.orden("tinta-notas guardar '" + encodeURIComponent(JSON.stringify(n)) + "'")
    }
    Connections {
        target: ini.cima
        function onSalida(orden, texto) {
            if (orden.indexOf("tinta-notas #") === 0) { try { ini.notas = JSON.parse(texto) } catch (e) {} }
        }
    }
    onVisibleChanged: if (visible) leerNotas()
    Component.onCompleted: leerNotas()

    readonly property date hoy: ini.cima ? ini.cima.ahora : new Date()
    property int anio: hoy.getFullYear()
    property int mes0: hoy.getMonth()
    property string elegido: C.claveDia(hoy.getFullYear(), hoy.getMonth(), hoy.getDate())
    function mover(d) { var f = new Date(anio, mes0 + d, 1); anio = f.getFullYear(); mes0 = f.getMonth() }

    RowLayout {
        anchors.fill: parent; spacing: 10

        // ---------------- Calendario ----------------
        Tarjeta {
            Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 1
            titulo: C.MESES[ini.mes0] + " " + ini.anio
            derecha: [
                Boton { icono: "izquierda"; onPulsado: ini.mover(-1) },
                Boton { icono: "derecha"; onPulsado: ini.mover(1) }
            ]
            Column {
                width: parent.width; spacing: 3
                Row {
                    Repeater { model: ["L", "M", "X", "J", "V", "S", "D"]
                        Text { width: parent.parent.width / 7; horizontalAlignment: Text.AlignHCenter; text: modelData
                            color: T.tenue; font.family: T.fuente; font.pixelSize: 11 } }
                }
                Repeater {
                    model: C.semanasMes(ini.anio, ini.mes0)
                    Row {
                        property var semana: modelData
                        Repeater {
                            model: semana
                            Item {
                                width: parent.parent.width / 7; height: 25
                                readonly property string k: C.claveDia(modelData.anio, modelData.mes0, modelData.dia)
                                readonly property bool esHoy: k === C.claveDia(ini.hoy.getFullYear(), ini.hoy.getMonth(), ini.hoy.getDate())
                                readonly property bool conNota: !!ini.notas[k]
                                Rectangle {
                                    anchors.centerIn: parent; width: 24; height: 24; radius: 12
                                    color: parent.esHoy ? T.acento : zonaDia.containsMouse ? Qt.rgba(1, 1, 1, 0.08) : "transparent"
                                    border.width: ini.elegido === parent.k && !parent.esHoy ? 1 : 0; border.color: T.acentoClaro
                                }
                                Text { anchors.centerIn: parent; text: modelData.dia
                                    color: parent.esHoy ? "#111" : modelData.fuera ? T.tenue : T.texto
                                    font.family: T.fuente; font.pixelSize: 11; font.weight: parent.esHoy ? Font.Bold : Font.Normal }
                                Rectangle { visible: parent.conNota; width: 4; height: 4; radius: 2
                                    anchors.horizontalCenter: parent.horizontalCenter; y: parent.height - 3
                                    color: parent.esHoy ? "#111" : T.acentoClaro }
                                MouseArea { id: zonaDia; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: ini.elegido = parent.k }
                            }
                        }
                    }
                }
                // Notas del día elegido
                Rectangle {
                    width: parent.width; height: Math.max(34, notasDia.implicitHeight + 12); radius: 11
                    color: Qt.rgba(1, 1, 1, 0.05)
                    Column {
                        id: notasDia; x: 9; y: 6; width: parent.width - 18; spacing: 3
                        readonly property var p: ini.elegido.split("-")
                        Repeater {
                            model: ini.notas[ini.elegido] || []
                            Row {
                                width: notasDia.width; spacing: 6
                                Text { width: parent.width - 22; text: modelData; color: T.texto; elide: Text.ElideRight
                                    font.family: T.fuente; font.pixelSize: 12 }
                                Icono { nombre: "cerrar"; lado: 12; opacity: quitar.containsMouse ? 1 : 0.55
                                    MouseArea { id: quitar; anchors.fill: parent; anchors.margins: -3; hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor; onClicked: ini.guardar(C.sinNota(ini.notas, ini.elegido, index)) } }
                            }
                        }
                        TextInput {
                            id: nueva; width: parent.width; color: T.texto; font.family: T.fuente; font.pixelSize: 12
                            selectionColor: T.acento; clip: true
                            Text { visible: !nueva.text && !nueva.activeFocus; color: T.tenue; font: nueva.font
                                text: Number(notasDia.p[2]) + " " + C.MESES[Number(notasDia.p[1]) - 1].toLowerCase() + " · añadir nota…" }
                            onAccepted: { ini.guardar(C.conNota(ini.notas, ini.elegido, text)); text = "" }
                        }
                    }
                }
            }
        }
    }
}

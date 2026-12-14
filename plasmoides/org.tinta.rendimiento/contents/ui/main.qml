import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5
import org.kde.ksysguard.sensors as Sensors
import "comun"
import "comun/Tema.js" as T

PlasmoidItem {
    id: root
    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    Sensors.Sensor { id: sCpu; sensorId: "cpu/all/usage"; updateRateLimit: T.portatil ? 3000 : 1500 }
    Sensors.Sensor { id: sTemp; sensorId: "cpu/all/averageTemperature"; updateRateLimit: T.portatil ? 3000 : 1500 }
    Sensors.Sensor { id: sRamU; sensorId: "memory/physical/used"; updateRateLimit: T.portatil ? 3000 : 1500 }
    Sensors.Sensor { id: sRamT; sensorId: "memory/physical/total" }

    function num(s) { var v = Number(s.value); return (s.value === undefined || s.value === null || isNaN(v)) ? NaN : v }
    function gb(b) { return (b / 1073741824).toFixed(1) }
    property var historial: []
    property real gpuUso: NaN
    property real vramU: NaN
    property real vramT: NaN
    property string aviso: ""
    property bool ocupado: false

    P5.DataSource {
        id: ex; engine: "executable"
        onNewData: (src, data) => {
            var out = (data["stdout"] || "").trim()
            if (src === "tinta-limpiar gpu") {
                var p = out.split(" "); root.gpuUso = Number(p[0]); root.vramU = Number(p[1]); root.vramT = Number(p[2])
            } else {
                var kb = Number(out) || 0
                root.aviso = "✓ Liberados " + (kb / 1048576 >= 0.1 ? (kb / 1048576).toFixed(1) + " GB" : Math.round(kb / 1024) + " MB")
                root.ocupado = false; quitarAviso.restart()
            }
            disconnectSource(src)
        }
    }
    function lanzar(orden) { if (ocupado) return; ocupado = true; aviso = ""; ex.connectSource("tinta-limpiar " + orden + " # " + Date.now()) }
    Timer { id: quitarAviso; interval: 3000; onTriggered: root.aviso = "" }
    Timer {
        interval: T.portatil ? 3000 : 1500; running: true; repeat: true; triggeredOnStart: true
        onTriggered: {
            ex.connectSource("tinta-limpiar gpu")
            var v = root.num(sCpu); if (isNaN(v)) return
            var h = root.historial.slice(); h.push(v); if (h.length > 20) h.shift(); root.historial = h
        }
    }

    fullRepresentation: Item {
        Layout.minimumWidth: 300; Layout.minimumHeight: 330; Layout.preferredWidth: 300; Layout.preferredHeight: 330

        Cristal { anchors.fill: parent }

        ColumnLayout {
            anchors.fill: parent; anchors.margins: 20; spacing: 12

            RowLayout {
                spacing: 9
                Punto { tono: T.ok; Layout.alignment: Qt.AlignVCenter }
                Text { text: "Rendimiento"; color: T.texto; font.family: T.fuente; font.pixelSize: 15; font.weight: Font.DemiBold; Layout.fillWidth: true }
                Text { text: "en directo"; color: T.suave; font.family: T.fuente; font.pixelSize: 11 }
            }

            // Historial de CPU
            Item {
                Layout.fillWidth: true; Layout.preferredHeight: 46
                Row {
                    anchors.bottom: parent.bottom; anchors.right: parent.right; spacing: 3
                    Repeater {
                        model: 20
                        Rectangle {
                            readonly property real v: { var h = root.historial, i = index - (20 - h.length); return i >= 0 ? h[i] : 0 }
                            width: (300 - 40 - 19 * 3) / 20; radius: 2; anchors.bottom: parent.bottom
                            height: Math.max(3, 46 * v / 100)
                            color: Qt.rgba(0.886, 0.345, 0.172, 0.35 + 0.65 * (index / 19))
                            Behavior on height { SpringAnimation { spring: 3; damping: 0.3 } }
                        }
                    }
                }
            }

            Fila { titulo: "CPU"; tono: T.acento; valor: root.num(sCpu) / 100
                dato: isNaN(root.num(sCpu)) ? "—" : Math.round(root.num(sCpu)) + "%" + (isNaN(root.num(sTemp)) ? "" : " · " + Math.round(root.num(sTemp)) + "°") }
            Fila { titulo: "RAM"; tono: T.acentoClaro; valor: root.num(sRamU) / root.num(sRamT)
                dato: isNaN(root.num(sRamU)) ? "—" : root.gb(root.num(sRamU)) + " / " + Math.round(root.num(sRamT) / 1073741824) + " GB" }
            Fila { titulo: "GPU"; tono: T.gpu; valor: root.gpuUso / 100
                dato: isNaN(root.gpuUso) ? "—" : Math.round(root.gpuUso) + "% · " + (root.vramU / 1073741824).toFixed(1) + " GB VRAM" }

            Item { Layout.fillHeight: true }

            Item {
                Layout.fillWidth: true; Layout.preferredHeight: 36
                RowLayout {
                    anchors.fill: parent; spacing: 8
                    opacity: root.aviso ? 0 : 1; Behavior on opacity { NumberAnimation { duration: 220 } }
                    Boton { texto: root.ocupado ? "Liberando…" : "Liberar memoria"; principal: true; Layout.fillWidth: true; onPulsado: root.lanzar("memoria") }
                    Boton { texto: "Borrar caché"; Layout.fillWidth: true; onPulsado: root.lanzar("cache") }
                }
                Text {
                    anchors.centerIn: parent; text: root.aviso; color: T.ok; font.family: T.fuente; font.pixelSize: 14; font.weight: Font.DemiBold
                    opacity: root.aviso ? 1 : 0; scale: root.aviso ? 1 : 0.8
                    Behavior on opacity { NumberAnimation { duration: 220 } }
                    Behavior on scale { NumberAnimation { duration: 380; easing.type: Easing.OutBack } }
                }
            }
        }
    }

    component Fila: ColumnLayout {
        property string titulo; property string dato; property real valor; property color tono
        Layout.fillWidth: true; spacing: 6
        RowLayout {
            Text { text: titulo; color: T.suave; font.family: T.fuente; font.pixelSize: 12; font.weight: Font.Medium; Layout.fillWidth: true }
            Text { text: dato; color: T.texto; font.family: T.fuente; font.pixelSize: 12; font.features: { "tnum": 1 } }
        }
        Barra { Layout.fillWidth: true; valor: isNaN(parent.valor) ? 0 : parent.valor; tono: parent.tono }
    }

    component Boton: Rectangle {
        id: b; property string texto; property bool principal: false; signal pulsado
        implicitHeight: 34; radius: 17
        color: principal ? (ma.containsMouse ? T.acentoClaro : T.acento) : (ma.containsMouse ? Qt.rgba(1,1,1,0.14) : Qt.rgba(1,1,1,0.07))
        border.width: principal ? 0 : 1; border.color: T.borde
        scale: ma.pressed ? 0.95 : 1; Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutBack } }
        Behavior on color { ColorAnimation { duration: 150 } }
        Text { anchors.centerIn: parent; text: b.texto; color: b.principal ? "#fff" : T.texto; font.family: T.fuente; font.pixelSize: 12; font.weight: Font.DemiBold }
        MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: b.pulsado() }
    }

    // Al apagar, cuando ya se han cerrado las ventanas, el widget se deshace en polvo (ver comun/Polvo.qml).
    Polvo { objetivo: root.fullRepresentationItem; retraso: 0 }
}

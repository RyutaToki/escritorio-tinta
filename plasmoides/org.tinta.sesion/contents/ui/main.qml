// Sesión: al pie del Riel, suspender (luna) y apagar (baldosa naranja tenue), como en la maqueta «Riel + panel».
// Apagar abre el diálogo de KDE (apagar, reiniciar, cerrar sesión), así un clic sin querer no apaga nada.
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5
import org.kde.kirigami as Kirigami
import "comun/Tema.js" as T

PlasmoidItem {
    id: root
    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    readonly property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical
    readonly property int lado: 42
    Layout.preferredWidth: vertical ? -1 : caja.implicitWidth; Layout.minimumWidth: vertical ? -1 : caja.implicitWidth
    Layout.preferredHeight: vertical ? caja.implicitHeight : -1; Layout.minimumHeight: vertical ? caja.implicitHeight : -1

    P5.DataSource { id: ex; engine: "executable"; onNewData: (src) => disconnectSource(src) }
    function orden(o) { ex.connectSource(o + " # " + Date.now()) }

    Grid {
        id: caja
        anchors.centerIn: parent
        columns: root.vertical ? 1 : -1; rows: root.vertical ? -1 : 1
        spacing: 8
        Repeater {
            model: [
                { icono: "system-suspend", texto: "Suspender", orden: "systemctl suspend", rojo: false },
                { icono: "system-shutdown", texto: "Apagar…", orden: "qdbus6 org.kde.LogoutPrompt /LogoutPrompt org.kde.LogoutPrompt.promptAll", rojo: true }
            ]
            delegate: Rectangle {
                required property var modelData
                width: root.lado; height: root.lado; radius: 12
                color: modelData.rojo ? Qt.rgba(226 / 255, 88 / 255, 44 / 255, zona.containsMouse ? 0.32 : 0.18)
                                      : Qt.rgba(1, 1, 1, zona.containsMouse ? 0.12 : 0.06)
                Behavior on color { ColorAnimation { duration: 150 } }
                scale: zona.pressed ? 0.92 : 1
                Behavior on scale { NumberAnimation { duration: 120 } }
                Kirigami.Icon { anchors.centerIn: parent; width: 18; height: 18; source: modelData.icono
                                isMask: true; color: modelData.rojo ? T.acentoClaro : T.texto }
                PlasmaCore.ToolTipArea { anchors.fill: parent; mainText: modelData.texto; location: Plasmoid.location
                    MouseArea { id: zona; anchors.fill: parent; hoverEnabled: true; onClicked: root.orden(modelData.orden) } }
            }
        }
    }
}

// Botón pequeño (copia del de Cima): icono opcional + texto, fondo que se ilumina al pasar.
import QtQuick
import "comun"
import "comun/Tema.js" as T

Rectangle {
    id: b
    property string texto
    property string icono
    signal pulsado()
    implicitWidth: fila.implicitWidth + (texto ? 20 : 10); implicitHeight: 24
    radius: 10; color: zona.containsMouse ? Qt.rgba(1, 1, 1, 0.15) : Qt.rgba(1, 1, 1, 0.08)
    Behavior on color { ColorAnimation { duration: 120 } }
    Row {
        id: fila; anchors.centerIn: parent; spacing: 5
        Icono { visible: !!b.icono; nombre: b.icono; lado: 13; anchors.verticalCenter: parent.verticalCenter }
        Text { visible: !!b.texto; text: b.texto; color: T.texto; font.family: T.fuente; font.pixelSize: 11
            anchors.verticalCenter: parent.verticalCenter }
    }
    MouseArea { id: zona; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: b.pulsado() }
}

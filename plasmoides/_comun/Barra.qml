// Barra de progreso redondeada con animación de muelle.
import QtQuick
import "Tema.js" as T
Rectangle {
    property real valor: 0; property color tono: T.acento
    height: 6; radius: 3; color: Qt.rgba(1, 1, 1, 0.08)
    Rectangle { height: parent.height; radius: 3; color: parent.tono
        width: Math.max(height, parent.width * Math.max(0, Math.min(1, parent.valor)))
        Behavior on width { SpringAnimation { spring: 2.2; damping: 0.28 } } }
}

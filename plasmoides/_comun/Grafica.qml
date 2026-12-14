// Gráfica de barras con el historial de un valor (0–100), las más recientes a la derecha y más opacas.
import QtQuick
import "Tema.js" as T

Row {
    id: g
    property var valores: []
    property color tono: T.acento
    property int barras: 16
    spacing: 2
    Repeater {
        model: g.barras
        Rectangle {
            readonly property real v: { var h = g.valores, i = index - (g.barras - h.length); return i >= 0 ? h[i] : 0 }
            width: (g.width - (g.barras - 1) * g.spacing) / g.barras; anchors.bottom: parent.bottom
            height: Math.max(2, g.height * Math.min(100, v) / 100); radius: 2
            color: Qt.rgba(g.tono.r, g.tono.g, g.tono.b, 0.35 + 0.65 * (index / (g.barras - 1)))
            Behavior on height { NumberAnimation { duration: 500; easing.type: Easing.OutCubic } }
        }
    }
}

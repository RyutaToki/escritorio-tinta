// Icono de trazo fino de Tinta (SVG de _comun/iconos), en crema o recoloreado (p. ej. T.acento o el negro del botón).
import QtQuick
import QtQuick.Effects

Item {
    id: i
    property string nombre: ""
    property int lado: 16
    property color color: "transparent"   // transparente = el crema del propio SVG
    implicitWidth: lado; implicitHeight: lado
    Image {
        id: img; anchors.fill: parent; visible: i.color.a === 0
        source: i.nombre ? Qt.resolvedUrl("iconos/" + i.nombre + ".svg") : ""
        sourceSize: Qt.size(i.lado * 2, i.lado * 2); smooth: true
    }
    MultiEffect {
        anchors.fill: parent; source: img; visible: i.color.a > 0
        colorization: 1.0; colorizationColor: i.color; brightness: i.color.hslLightness < 0.3 ? -1 : 0
    }
}

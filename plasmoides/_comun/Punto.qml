// Punto que late.
import QtQuick
import "Tema.js" as T
Rectangle {
    id: p; property color tono: "#e2582c"; property int periodo: 1600
    width: 8; height: 8; radius: 4; color: tono
    Rectangle { anchors.centerIn: parent; width: parent.width; height: width; radius: width / 2; color: "transparent"; border.color: p.tono; border.width: 1.5; opacity: T.portatil ? 0.35 : 1
        SequentialAnimation on scale { running: p.visible && !T.portatil; loops: Animation.Infinite; NumberAnimation { from: 1; to: 2.6; duration: p.periodo; easing.type: Easing.OutCubic } }
        SequentialAnimation on opacity { running: p.visible && !T.portatil; loops: Animation.Infinite; NumberAnimation { from: 0.7; to: 0; duration: p.periodo; easing.type: Easing.OutCubic } } }
}

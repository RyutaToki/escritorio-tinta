// Una notificación del panel de avisos: baldosa con el icono, app, resumen · cuerpo, hace cuánto y ✕.
import QtQuick
import org.kde.kirigami as Kirigami
import "comun"
import "comun/Tema.js" as T

Rectangle {
    id: a
    property string app
    property string resumen
    property string cuerpo
    property string icono
    property date creada
    property date ahora
    signal cerrar()

    height: 58; radius: 14
    color: zona.containsMouse ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(1, 1, 1, 0.05)
    Behavior on color { ColorAnimation { duration: 120 } }
    MouseArea { id: zona; anchors.fill: parent; hoverEnabled: true }

    function haceCuanto() {
        var s = Math.max(0, (a.ahora - a.creada) / 1000)
        if (isNaN(s) || s < 60) return "ahora"
        if (s < 3600) return Math.floor(s / 60) + " min"
        if (s < 86400) return Math.floor(s / 3600) + " h"
        return Math.floor(s / 86400) + " d"
    }

    Rectangle {
        id: baldosa; x: 10; anchors.verticalCenter: parent.verticalCenter; width: 34; height: 34; radius: 10
        color: Qt.rgba(226 / 255, 88 / 255, 44 / 255, 0.18)
        Kirigami.Icon { anchors.centerIn: parent; width: 20; height: 20; source: a.icono || "preferences-desktop-notification" }
    }
    Column {
        anchors.left: baldosa.right; anchors.leftMargin: 10; anchors.right: lado.left; anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter; spacing: 2
        Text { width: parent.width; elide: Text.ElideRight; color: T.texto; font.family: T.fuente; font.pixelSize: 12
            font.weight: Font.DemiBold; text: a.app || a.resumen }
        Text { width: parent.width; elide: Text.ElideRight; color: T.suave; font.family: T.fuente; font.pixelSize: 11
            textFormat: Text.PlainText
            text: (a.app ? a.resumen + (a.cuerpo ? " · " : "") : "") + a.cuerpo.replace(/<[^>]*>/g, "") }
    }
    Item {
        id: lado; anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter
        width: Math.max(hora.implicitWidth, 14); height: 30
        Text { id: hora; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
            visible: !zona.containsMouse && !zonaX.containsMouse
            text: a.haceCuanto(); color: T.tenue; font.family: T.fuente; font.pixelSize: 10 }
        Icono {
            nombre: "cerrar"; lado: 13; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
            visible: zona.containsMouse || zonaX.containsMouse; opacity: zonaX.containsMouse ? 1 : 0.6
            MouseArea { id: zonaX; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true
                cursorShape: Qt.PointingHandCursor; onClicked: a.cerrar() }
        }
    }
}

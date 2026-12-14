// Pestaña de Cima: hora, fecha, CPU y RAM en minibarras y la campana con el número de notificaciones.
import QtQuick
import org.kde.ksysguard.sensors as Sensors
import "comun"
import "comun/Tema.js" as T
import "Cima.js" as C

Row {
    id: p
    property var cima
    spacing: 18
    readonly property int ritmo: T.portatil ? 3000 : 1500

    Sensors.Sensor { id: sCpu; sensorId: "cpu/all/usage"; updateRateLimit: p.ritmo; enabled: p.visible }
    Sensors.Sensor { id: sRamU; sensorId: "memory/physical/used"; updateRateLimit: p.ritmo; enabled: p.visible }
    Sensors.Sensor { id: sRamT; sensorId: "memory/physical/total" }
    function frac(v, t) { v = Number(v); t = Number(t); return (isFinite(v) && isFinite(t) && t > 0) ? Math.max(0, Math.min(1, v / t)) : 0 }

    component Mini: Row {
        property string titulo
        property real valor
        spacing: 6
        anchors.verticalCenter: parent.verticalCenter
        Text { text: parent.titulo; color: T.texto; font.family: T.fuente; font.pixelSize: 13; anchors.verticalCenter: parent.verticalCenter }
        Rectangle {
            width: 36; height: 5; radius: 3; color: Qt.rgba(1, 1, 1, 0.13); anchors.verticalCenter: parent.verticalCenter
            Rectangle { width: parent.width * parent.parent.valor; height: parent.height; radius: 3; color: T.acento
                Behavior on width { NumberAnimation { duration: 700; easing.type: Easing.OutCubic } } }
        }
    }

    Text { text: Qt.formatTime(p.cima ? p.cima.ahora : new Date(), "HH:mm"); color: T.texto
        font.family: T.reloj; font.pixelSize: 18; font.weight: Font.DemiBold; anchors.verticalCenter: parent.verticalCenter }
    Text { text: C.fechaCorta(p.cima ? p.cima.ahora : new Date()); color: T.suave
        font.family: T.fuente; font.pixelSize: 13; anchors.verticalCenter: parent.verticalCenter }
    Mini { titulo: "CPU"; valor: p.frac(sCpu.value, 100) }
    Mini { titulo: "RAM"; valor: p.frac(sRamU.value, sRamT.value) }
    Row {
        spacing: 4; anchors.verticalCenter: parent.verticalCenter
        readonly property int n: p.cima && p.cima.notis ? p.cima.notis.count : 0
        Icono { nombre: "campana"; lado: 16; anchors.verticalCenter: parent.verticalCenter }
        Rectangle {
            visible: parent.n > 0; anchors.verticalCenter: parent.verticalCenter
            width: Math.max(18, cuenta.implicitWidth + 10); height: 16; radius: 8; color: T.acento
            Text { id: cuenta; anchors.centerIn: parent; text: parent.parent.n > 99 ? "99+" : parent.parent.n
                color: "#111"; font.family: T.fuente; font.pixelSize: 11; font.weight: Font.Bold }
        }
    }
}

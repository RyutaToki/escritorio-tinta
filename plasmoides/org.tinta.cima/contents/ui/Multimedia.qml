// Sección Multimedia de Cima: lo que suena (MPRIS) y los fondos de pantalla (tinta-fondo).
import QtQuick
import QtQuick.Layouts
import QtCore
import org.kde.plasma.private.mpris as Mpris
import "comun"
import "comun/Tema.js" as T
import "Cima.js" as C

Item {
    id: mm
    property var cima

    // ---------------- Reproductor ----------------
    Mpris.Mpris2Model { id: mpris }
    readonly property var jugador: mpris.currentPlayer
    readonly property bool sonando: !!jugador && jugador.playbackStatus === Mpris.PlaybackStatus.Playing
    Timer { interval: 1000; running: mm.visible && mm.sonando; repeat: true; onTriggered: if (mm.jugador) mm.jugador.updatePosition() }
    function tiempo(us) {
        if (!(us > 0)) return "0:00"
        var s = Math.floor(us / 1e6), h = Math.floor(s / 3600), m = Math.floor(s % 3600 / 60), r = s % 60
        return (h ? h + ":" + ("0" + m).slice(-2) : m) + ":" + ("0" + r).slice(-2)
    }

    // ---------------- Fondos ----------------
    property var fondos: ({ actual: "", fondos: [], auto: false, minutos: 60 })
    function fondo(o) { if (mm.cima) mm.cima.orden("tinta-fondo " + o) }
    Connections {
        target: mm.cima
        function onSalida(orden, texto) {
            if (orden.indexOf("tinta-fondo ") === 0) { try { mm.fondos = JSON.parse(texto) } catch (e) {} }
        }
    }
    onVisibleChanged: if (visible) fondo("estado")
    Component.onCompleted: fondo("estado")
    function url(ruta) { return "file://" + ruta.split("/").map(encodeURIComponent).join("/") }
    function abrirCarpeta() {
        Qt.openUrlExternally(StandardPaths.writableLocation(StandardPaths.PicturesLocation) + "/Fondos de pantalla")
        mm.cima.cerrar()
    }

    RowLayout {
        anchors.fill: parent; spacing: 10

        // ---------------- Sonando ----------------
        Tarjeta {
            Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 1
            titulo: "Sonando"
            Column {
                width: parent.width; spacing: 12
                Row {
                    spacing: 13; width: parent.width
                    Rectangle {
                        width: 100; height: 100; radius: 16; clip: true
                        gradient: Gradient { GradientStop { position: 0; color: T.acento } GradientStop { position: 1; color: "#5a2b1c" } }
                        Image { id: portada; anchors.fill: parent; source: mm.jugador ? mm.jugador.artUrl : ""
                            fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(200, 200); asynchronous: true }
                        Icono { anchors.centerIn: parent; nombre: "musica"; lado: 34; visible: portada.status !== Image.Ready }
                    }
                    Column {
                        width: parent.width - 113; anchors.verticalCenter: parent.verticalCenter; spacing: 2
                        Text { width: parent.width; elide: Text.ElideRight; color: T.texto; font.family: T.fuente; font.pixelSize: 15
                            font.weight: Font.DemiBold; text: mm.jugador && mm.jugador.track ? mm.jugador.track : "No suena nada" }
                        Text { width: parent.width; elide: Text.ElideRight; color: T.suave; font.family: T.fuente; font.pixelSize: 12
                            text: mm.jugador ? (mm.jugador.artist || "") : "Pon música o un vídeo" }
                        Text { width: parent.width; elide: Text.ElideRight; color: T.tenue; font.family: T.fuente; font.pixelSize: 11
                            text: mm.jugador ? (mm.jugador.identity || "") : "" }
                    }
                }
                Column {
                    width: parent.width; spacing: 5; visible: !!mm.jugador && mm.jugador.length > 0
                    Barra { width: parent.width; height: 4; tono: T.acento
                        valor: mm.jugador && mm.jugador.length > 0 ? Math.min(1, mm.jugador.position / mm.jugador.length) : 0 }
                    Item { width: parent.width; height: 14
                        Text { text: mm.tiempo(mm.jugador ? mm.jugador.position : 0); color: T.suave; font.family: T.fuente; font.pixelSize: 11 }
                        Text { anchors.right: parent.right; text: mm.tiempo(mm.jugador ? mm.jugador.length : 0); color: T.suave
                            font.family: T.fuente; font.pixelSize: 11 } }
                }
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter; spacing: 18
                    opacity: mm.jugador ? 1 : 0.35; enabled: !!mm.jugador
                    component Ctl: Rectangle {
                        property string icono; property bool principal: false; signal pulsado()
                        width: principal ? 44 : 34; height: width; radius: width / 2
                        anchors.verticalCenter: parent.verticalCenter
                        color: principal ? (z.containsMouse ? T.acentoClaro : T.acento) : z.containsMouse ? Qt.rgba(1, 1, 1, 0.08) : "transparent"
                        Icono { anchors.centerIn: parent; nombre: parent.icono; lado: parent.principal ? 22 : 20
                            color: parent.principal ? "#111111" : "transparent" }
                        MouseArea { id: z; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: parent.pulsado() }
                    }
                    Ctl { icono: "anterior"; onPulsado: mm.jugador.Previous() }
                    Ctl { icono: mm.sonando ? "pausa" : "play"; principal: true; onPulsado: mm.jugador.PlayPause() }
                    Ctl { icono: "siguiente"; onPulsado: mm.jugador.Next() }
                }
            }
        }

        // ---------------- Fondo de pantalla ----------------
        Tarjeta {
            Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 1
            titulo: "Fondo de pantalla"
            derecha: [
                Boton { icono: "carpeta"; texto: "Carpeta"; onPulsado: mm.abrirCarpeta() },
                Boton { icono: "azar"; texto: "Al azar"; onPulsado: mm.fondo("azar") }
            ]
            GridView {
                id: rejilla
                width: parent.width; height: parent.height - 40; clip: true
                cellWidth: width / 3; cellHeight: cellWidth * 9 / 16 + 8
                boundsBehavior: Flickable.StopAtBounds
                model: mm.fondos.fondos.concat(["+"])
                delegate: Item {
                    width: rejilla.cellWidth; height: rejilla.cellHeight
                    readonly property bool mas: modelData === "+"
                    readonly property bool actual: modelData === mm.fondos.actual
                    Rectangle {
                        id: marco; x: 3; y: 3; width: parent.width - 6; height: width * 9 / 16; radius: 11
                        color: Qt.rgba(1, 1, 1, 0.06); clip: true
                        scale: zm.containsMouse ? 1.04 : 1
                        Behavior on scale { NumberAnimation { duration: 150 } }
                        Image { anchors.fill: parent; anchors.margins: 2; visible: !parent.parent.mas
                            source: parent.parent.mas ? "" : mm.url(modelData); fillMode: Image.PreserveAspectCrop
                            sourceSize: Qt.size(240, 135); asynchronous: true }
                        Icono { anchors.centerIn: parent; visible: parent.parent.mas; nombre: "mas"; lado: 20; opacity: 0.7 }
                        Rectangle { anchors.fill: parent; radius: parent.radius; color: "transparent"
                            border.width: 2; border.color: parent.parent.actual ? T.acento : "transparent" }
                        MouseArea { id: zm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: parent.parent.mas ? mm.abrirCarpeta() : mm.fondo("poner " + mm.cima.citar(modelData)) }
                    }
                }
            }
            // Cambio automático: interruptor y − / + de 30 en 30 min
            RowLayout {
                anchors.bottom: parent.bottom; width: parent.width; spacing: 8; height: 24
                Rectangle {
                    id: interruptor; Layout.preferredWidth: 32; Layout.preferredHeight: 18; radius: 9
                    color: mm.fondos.auto ? T.acento : Qt.rgba(1, 1, 1, 0.19)
                    Behavior on color { ColorAnimation { duration: 150 } }
                    Rectangle { width: 14; height: 14; radius: 7; y: 2; x: mm.fondos.auto ? 16 : 2; color: "white"
                        Behavior on x { NumberAnimation { duration: 150 } } }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onClicked: mm.fondo("auto " + (mm.fondos.auto ? "off" : "on")) }
                }
                Text { text: "Cambio automático"; color: T.texto; font.family: T.fuente; font.pixelSize: 12
                    Layout.fillWidth: true; elide: Text.ElideRight }
                Row {
                    id: intervalo; spacing: 4
                    opacity: mm.fondos.auto ? 1 : 0.4; enabled: mm.fondos.auto
                    Boton { icono: "menos"; onPulsado: mm.fondo("intervalo " + C.pasoIntervalo(mm.fondos.minutos, -1)) }
                    Text { width: 96; horizontalAlignment: Text.AlignHCenter; anchors.verticalCenter: parent.verticalCenter
                        text: C.textoIntervalo(mm.fondos.minutos); color: T.texto; font.family: T.fuente; font.pixelSize: 12
                        font.weight: Font.DemiBold }
                    Boton { icono: "mas"; onPulsado: mm.fondo("intervalo " + C.pasoIntervalo(mm.fondos.minutos, 1)) }
                }
            }
        }
    }
}

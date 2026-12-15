// Notificación emergente de Tinta: una tarjeta de cristal (fondo de diálogo del tema, desenfoque real de KWin)
// arriba a la derecha, con el mismo aspecto que las baldosas del panel de avisos.
// Sustituye a las emergentes de Plasma (su applet de notificaciones se quita de la bandeja: ver disposicion.js).
// main.qml crea una por aviso y las apila; esta solo se dibuja, cuenta su tiempo y avisa de lo que pulsa el usuario.
import QtQuick
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.kquickcontrolsaddons as KQCA
import "comun"
import "comun/Tema.js" as T

PlasmaCore.Dialog {
    id: e
    property string app
    property string resumen
    property string cuerpo
    property string icono
    property var imagen                  // imagen que manda la app (foto del contacto, portada…), o nada
    property var acciones: []            // [{nombre, etiqueta}]
    property bool conAccion: false       // tiene acción por defecto (pulsar la tarjeta)
    property bool critica: false
    property int tiempo: 5000            // ms hasta caducar; 0 = no caduca sola
    property int ancho: 380
    property bool pausada: false         // el panel de avisos está abierto: no cuenta el tiempo
    signal caducar()
    signal cerrar()
    signal pulsar()
    signal accion(string nombre)

    location: PlasmaCore.Types.Floating
    type: PlasmaCore.Dialog.Notification
    flags: Qt.WindowStaysOnTopHint | Qt.FramelessWindowHint | Qt.WindowDoesNotAcceptFocus
    hideOnWindowDeactivate: false
    title: "tinta-emergente"

    readonly property bool encima: zona.containsMouse || zonaX.containsMouse || botones.dentro

    // Cuenta atrás: se para con el ratón encima y se reinicia entera al salir (como Plasma).
    property real restante: 1
    NumberAnimation on restante {
        id: cuenta; from: 1; to: 0; duration: Math.max(1, e.tiempo)
        running: e.visible && e.tiempo > 0 && !e.encima && !e.pausada
        onFinished: e.caducar()
    }
    onEncimaChanged: if (!encima && e.tiempo > 0) { cuenta.stop(); e.restante = 1; cuenta.restart() }

    mainItem: Item {
        id: tarjeta
        width: e.ancho - e.margins.left - e.margins.right
        height: Math.max(cabeza.height, columna.implicitHeight) + (botones.visible ? botones.height + 12 : 0) + 6

        MouseArea {
            id: zona; anchors.fill: parent; anchors.margins: -16; hoverEnabled: true
            cursorShape: e.conAccion ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: e.conAccion ? e.pulsar() : e.cerrar()
        }

        // Icono de la app (o la imagen del aviso) en la baldosa naranja de Tinta
        Rectangle {
            id: cabeza; width: 40; height: 40; radius: 12; y: 2
            color: Qt.rgba(226 / 255, 88 / 255, 44 / 255, e.critica ? 0.4 : 0.18)
            clip: true
            Kirigami.Icon { anchors.centerIn: parent; width: 22; height: 22; visible: !foto.visible
                source: e.icono || "preferences-desktop-notification" }
            KQCA.QImageItem { id: foto; anchors.fill: parent; fillMode: KQCA.QImageItem.PreserveAspectCrop
                image: e.imagen ? e.imagen : undefined; visible: !!e.imagen && !foto.null }
        }

        Column {
            id: columna
            anchors.left: cabeza.right; anchors.leftMargin: 12; anchors.right: parent.right; anchors.rightMargin: 20
            spacing: 3
            Row {
                spacing: 6
                Text { text: e.app || "Aviso"; color: T.suave; font.family: T.fuente; font.pixelSize: 11
                    font.letterSpacing: 0.4 }
                Text { text: "· ahora"; color: T.tenue; font.family: T.fuente; font.pixelSize: 11 }
            }
            Text { width: parent.width; visible: !!e.resumen; text: e.resumen; color: T.texto; elide: Text.ElideRight
                font.family: T.fuente; font.pixelSize: 13; font.weight: Font.DemiBold; textFormat: Text.PlainText }
            Text { width: parent.width; visible: !!text; color: T.suave; font.family: T.fuente; font.pixelSize: 12
                wrapMode: Text.Wrap; maximumLineCount: 3; elide: Text.ElideRight; textFormat: Text.PlainText
                lineHeight: 1.1
                text: e.cuerpo.replace(/<br\s*\/?>/gi, "\n").replace(/<[^>]*>/g, "").replace(/&amp;/g, "&")
                              .replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, "\"").trim() }
        }

        // ✕ arriba a la derecha (siempre algo visible, más al pasar)
        Icono {
            nombre: "cerrar"; lado: 12; anchors.right: parent.right; anchors.rightMargin: -2; y: 1
            opacity: zonaX.containsMouse ? 1 : (e.encima ? 0.7 : 0.35)
            Behavior on opacity { NumberAnimation { duration: 120 } }
            MouseArea { id: zonaX; anchors.fill: parent; anchors.margins: -8; hoverEnabled: true
                cursorShape: Qt.PointingHandCursor; onClicked: e.cerrar() }
        }

        // Acciones de la app (Responder, Abrir…) como los botones del panel
        Flow {
            id: botones
            property bool dentro: false
            visible: e.acciones.length > 0
            anchors.left: columna.left; anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.bottomMargin: 6
            spacing: 6
            Repeater {
                model: e.acciones
                Boton { texto: modelData.etiqueta; onPulsado: e.accion(modelData.nombre)
                    HoverHandler { onHoveredChanged: botones.dentro = hovered } }
            }
        }

        // Tiempo que le queda: hilo naranja que se consume por abajo
        Rectangle {
            visible: e.tiempo > 0
            anchors.bottom: parent.bottom; anchors.bottomMargin: -10; x: 0
            width: parent.width * e.restante; height: 2; radius: 1
            color: T.acento; opacity: 0.85
        }
    }
}

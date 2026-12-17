// Aviso de Tinta (volumen, brillo, micro…): sustituye al de Plasma. plasmashell carga el tipo Osd del módulo
// org.kde.plasma.workspace.osd; tema/osd/instalar-osd.sh pone este delante solo para plasmashell (QML_IMPORT_PATH).
// Una cápsula de cristal (el fondo de diálogo de Tinta, que KWin desenfoca) bajo el tiempo del reloj lateral, encima
// de las ventanas y sin capturar clics: icono, qué es, una barra fina y el número. Mide siempre lo mismo, así que al
// subir o bajar no baila nada.
import QtQuick
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import "Tema.js" as T
import "Osd.js" as O

PlasmaCore.Dialog {
    id: root
    // Lo que rellena plasmashell
    property int timeout: 1800
    property var osdValue
    property int osdMaxValue: 100
    property string osdAdditionalText
    property string icon
    property bool showingProgress: false

    title: "tinta-osd"
    location: PlasmaCore.Types.Floating
    type: PlasmaCore.Dialog.Notification          // el tipo OSD lo centra KWin; así queda donde se le dice
    flags: Qt.WindowStaysOnTopHint | Qt.FramelessWindowHint | Qt.WindowDoesNotAcceptFocus
    outputOnly: true
    hideOnWindowDeactivate: false

    readonly property var sitio: O.sitio(lienzo.pantallaAncho, lienzo.pantallaAlto, width, height)
    x: lienzo.pantallaX + sitio.x
    y: lienzo.pantallaY + sitio.y

    readonly property real fr: O.fraccion(osdValue, osdMaxValue)

    mainItem: Item {
        id: lienzo
        readonly property real pantallaX: Screen.virtualX
        readonly property real pantallaY: Screen.virtualY
        readonly property real pantallaAncho: Screen.width > 0 ? Screen.width : 1920
        readonly property real pantallaAlto: Screen.height > 0 ? Screen.height : 1080
        readonly property real e: pantallaAlto / 1080          // escala: diseñado a 1080 px
        width: Math.round(260 * e); height: Math.round(46 * e)

        Kirigami.Icon {
            id: icono
            anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter
            width: Math.round(22 * lienzo.e); height: width
            source: root.icon; color: T.texto; isMask: true
            visible: root.icon !== ""
        }

        // Con valor: qué es y la barra, y el número a la derecha (ancho fijo para tres cifras)
        Item {
            visible: root.showingProgress
            anchors { left: icono.visible ? icono.right : parent.left; leftMargin: icono.visible ? 14 * lienzo.e : 0
                      right: numero.left; rightMargin: 14 * lienzo.e; verticalCenter: parent.verticalCenter }
            height: parent.height
            Text {
                text: O.etiqueta(root.icon)
                y: 0.12 * parent.height
                color: T.suave
                font.family: T.fuente; font.pixelSize: 10.5 * lienzo.e; font.letterSpacing: 1.6 * lienzo.e
            }
            Rectangle {   // pista
                id: pista
                anchors.left: parent.left; anchors.right: parent.right
                y: 0.66 * parent.height; height: Math.max(3, Math.round(4 * lienzo.e)); radius: height / 2
                color: Qt.rgba(243 / 255, 239 / 255, 233 / 255, 0.16)
                Rectangle {   // relleno naranja con un brillo suave
                    height: parent.height; radius: parent.radius
                    width: Math.max(root.fr > 0 ? height : 0, parent.width * root.fr)
                    color: T.acento
                    Behavior on width { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                }
            }
        }
        Text {
            id: numero
            visible: root.showingProgress
            anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
            width: Math.round(56 * lienzo.e); horizontalAlignment: Text.AlignRight
            text: O.texto(root.osdValue, true, "")
            color: T.acento
            font.family: T.reloj; font.weight: Font.DemiBold; font.pixelSize: 26 * lienzo.e
            font.features: { "tnum": 1 }
        }

        // Sin valor (distribución de teclado, «Audio silenciado»…): el texto de Plasma, centrado en lo que queda
        Text {
            visible: !root.showingProgress
            anchors { left: icono.visible ? icono.right : parent.left; leftMargin: icono.visible ? 14 * lienzo.e : 0
                      right: parent.right; verticalCenter: parent.verticalCenter }
            text: O.texto(root.osdValue, false, root.osdAdditionalText)
            color: T.texto
            font.family: T.fuente; font.weight: Font.Medium; font.pixelSize: 15 * lienzo.e
            elide: Text.ElideRight
        }
    }
}

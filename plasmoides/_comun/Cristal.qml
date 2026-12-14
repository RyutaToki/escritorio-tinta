// Tarjeta de cristal oscuro: el fondo de pantalla desenfocado detrás, tinte tinta, borde y brillo arriba.
// En el escritorio no hay desenfoque real detrás de un widget, así que se dibuja el fondo recortado y desenfocado.
import QtQuick
import QtQuick.Effects
import QtQuick.Window
import Qt.labs.folderlistmodel
import "Tema.js" as T

Item {
    id: c
    property real radio: T.radio
    property color tinte: T.cristal
    property bool moviendo: false        // true mientras se anima su posición: recalcula el fondo cada fotograma
    property point pos: Qt.point(0, 0)
    // Dentro de una ventana flotante (no del escritorio): dónde está la ventana en la pantalla y cuánto mide esta.
    property point origen: Qt.point(0, 0)
    property size pantalla: Qt.size(0, 0)
    function actualizar() { var p = c.mapToItem(null, 0, 0); if (p.x !== pos.x || p.y !== pos.y) pos = p }
    Component.onCompleted: Qt.callLater(actualizar)
    onWidthChanged: actualizar(); onHeightChanged: actualizar()
    Timer { interval: c.moviendo ? 16 : 1500; running: c.visible; repeat: true; onTriggered: c.actualizar() }

    // El fondo rota: se vigila la carpeta y se usa el archivo más nuevo (los nombres llevan la época)
    FolderListModel {
        id: carpeta; folder: T.carpetaFondo; nameFilters: ["fondo-*.jpg"]; showDirs: false
        sortField: FolderListModel.Name; sortReversed: true
    }
    readonly property url fondoActual: carpeta.status === FolderListModel.Ready && carpeta.count > 0 ? carpeta.get(0, "fileUrl") : T.fondo

    RectangularShadow { anchors.fill: parent; radius: c.radio; blur: 34; spread: -4; offset.y: 10; color: Qt.rgba(0, 0, 0, 0.38) }

    Item {
        id: fuente; anchors.fill: parent; visible: false; clip: true
        Image {
            x: -c.pos.x - c.origen.x; y: -c.pos.y - c.origen.y
            width: c.pantalla.width > 0 ? c.pantalla.width : c.Window.window ? c.Window.window.width : 1920
            height: c.pantalla.height > 0 ? c.pantalla.height : c.Window.window ? c.Window.window.height : 1080
            source: c.fondoActual; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(960, 540); asynchronous: true; cache: true
        }
    }
    Rectangle { id: mascara; anchors.fill: parent; radius: c.radio; visible: false; layer.enabled: true }
    MultiEffect {
        anchors.fill: parent; source: fuente; autoPaddingEnabled: false
        blurEnabled: true; blur: 1.0; blurMax: 56; blurMultiplier: 0.6; saturation: -0.15; brightness: -0.05
        maskEnabled: true; maskSource: mascara
    }
    Rectangle { anchors.fill: parent; radius: c.radio; color: c.tinte; border.width: 1; border.color: T.borde }
    Rectangle {   // brillo fino arriba
        x: c.radio * 0.8; width: parent.width - c.radio * 1.6; y: 0.5; height: 1
        gradient: Gradient { orientation: Gradient.Horizontal
            GradientStop { position: 0; color: "transparent" } GradientStop { position: 0.5; color: T.brillo } GradientStop { position: 1; color: "transparent" } }
    }
}

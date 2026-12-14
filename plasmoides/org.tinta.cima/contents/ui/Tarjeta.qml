// Tarjeta de las secciones de Cima: fondo claro translúcido, título en versalitas y, a la derecha, un dato o botones.
import QtQuick
import "comun/Tema.js" as T

Rectangle {
    id: t
    property string titulo
    property alias derecha: hueco.data      // lo que va a la derecha del título
    default property alias contenido: cuerpo.data
    radius: 18; color: Qt.rgba(1, 1, 1, 0.06); border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.09)
    Text { id: tit; x: 13; y: 11; text: t.titulo.toUpperCase(); color: T.suave
        font.family: T.fuente; font.pixelSize: 11; font.letterSpacing: 0.7 }
    Row { id: hueco; anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: tit.verticalCenter; spacing: 6 }
    Item { id: cuerpo; x: 13; y: 34; width: parent.width - 26; height: parent.height - 46 }
}

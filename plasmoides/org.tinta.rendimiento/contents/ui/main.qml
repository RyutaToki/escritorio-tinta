import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import "comun"
import "comun/Tema.js" as T

PlasmoidItem {
    id: root
    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    fullRepresentation: Item {
        id: cuerpo
        Layout.minimumWidth: 300; Layout.minimumHeight: 330; Layout.preferredWidth: 300; Layout.preferredHeight: 330

        // Plasma puede reservar una franja arriba y no dejar poner widgets en ella:
        // el widget se dibuja desplazado hacia arriba hasta quedar en la esquina.
        readonly property int margenArriba: 16
        property real subir: 0
        transform: Translate { y: -cuerpo.subir }
        function colocar() {
            var y = cuerpo.mapToItem(null, 0, 0).y + subir   // posición sin el desplazamiento
            var s = Math.max(0, y - margenArriba)
            if (Math.abs(s - subir) > 0.5) subir = s
        }
        Component.onCompleted: Qt.callLater(colocar)
        Timer { interval: 2000; running: true; repeat: true; onTriggered: cuerpo.colocar() }

        PanelRendimiento { anchors.fill: parent }
    }

    // Al apagar, cuando ya se han cerrado las ventanas, el widget se deshace en polvo (ver comun/Polvo.qml).
    Polvo { objetivo: root.fullRepresentationItem; retraso: 0 }
}

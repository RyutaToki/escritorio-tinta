// Reloj lateral de Tinta: un gran anillo que asoma por el borde derecho. Su mitad visible son 12 horas (de arriba abajo,
// empezando en las 12, sin AM/PM); las marcas de las horas pasadas se encienden en naranja y un punto luminoso marca el momento.
// Dentro, la hora: horas en contorno crema, minutos en naranja, y la fecha espaciada.
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import "comun"
import "comun/Tema.js" as T
import "Reloj.js" as R

PlasmoidItem {
    id: root
    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    fullRepresentation: Item {
        id: caja
        Layout.minimumWidth: 300; Layout.minimumHeight: 600
        property date ahora: new Date()
        Timer { interval: T.portatil ? 20000 : 5000; running: true; repeat: true
            onTriggered: { var d = new Date(); if (d.getMinutes() !== caja.ahora.getMinutes()) caja.ahora = d } }
        // La esfera va en capas que solo se repintan cuando cambia lo suyo (ver Esfera.qml)
        Esfera { anchors.fill: parent; ahora: caja.ahora }
    }
    // Al apagar, cuando ya se han cerrado las ventanas, el reloj se deshace en polvo (ver comun/Polvo.qml).
    Polvo { objetivo: root.fullRepresentationItem; retraso: 0 }
}

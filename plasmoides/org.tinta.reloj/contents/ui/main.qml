// Reloj lateral de Tinta: un gran anillo que asoma por el borde derecho. Su mitad visible son 12 horas (de arriba abajo,
// empezando en las 12, sin AM/PM); las marcas de las horas pasadas se encienden en naranja y un punto luminoso marca el momento.
// Dentro, la hora: horas en contorno crema, minutos en naranja, y la fecha espaciada.
import QtQuick
import QtQuick.Window
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5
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
        // La esfera va pegada al borde derecho de la pantalla y a todo su alto, esté donde esté la caja del widget
        // (Plasma a veces la deja algo separada del borde): así el semicírculo siempre sale del lateral.
        property point origen: Qt.point(0, 0)            // esquina de la caja en la pantalla
        function situar() { var p = caja.mapToItem(null, 0, 0); if (p.x !== origen.x || p.y !== origen.y) origen = p }
        // Plasma mueve la caja cuando cambia el hueco libre de la pantalla (p. ej. el Anillo saca y esconde el Riel):
        // se recoloca en el acto siguiendo a todos sus contenedores, no al siguiente tic del temporizador.
        function vigilar() { for (var it = caja.parent; it; it = it.parent) { it.xChanged.connect(situar); it.yChanged.connect(situar) } }
        Component.onCompleted: { situar(); vigilar() }
        onParentChanged: { situar(); vigilar() }
        onWidthChanged: situar(); onHeightChanged: situar()
        Timer { interval: 3000; running: true; repeat: true; onTriggered: caja.situar() }   // por si acaso
        // La esfera va en capas que solo se repintan cuando cambia lo suyo (ver Esfera.qml)
        Esfera {
            readonly property real pantallaAncho: caja.Window.width > 0 ? caja.Window.width : caja.origen.x + caja.width
            readonly property real pantallaAlto: caja.Window.height > 0 ? caja.Window.height : caja.height
            width: Math.ceil(0.42 * pantallaAlto); height: pantallaAlto
            x: pantallaAncho - width - caja.origen.x; y: -caja.origen.y
            ahora: caja.ahora
            tiempo: root.tiempo
        }
    }
    // El tiempo (bin/tinta-tiempo, con su propia caché): al cargar y cada 30 min
    property var tiempo: ({})
    P5.DataSource {
        id: ex; engine: "executable"
        onNewData: (src, data) => {
            try { root.tiempo = JSON.parse(data["stdout"] || "{}") } catch (e) { root.tiempo = {} }
            disconnectSource(src)
        }
    }
    Timer { interval: (root.tiempo.temp !== undefined ? 30 : 5) * 60 * 1000   // sin dato (sin red al arrancar): reintenta antes
        running: true; repeat: true; triggeredOnStart: true
        onTriggered: ex.connectSource("$HOME/.local/bin/tinta-tiempo # " + Date.now()) }

    // Al apagar, cuando ya se han cerrado las ventanas, el reloj se deshace en polvo (ver comun/Polvo.qml).
    Polvo { objetivo: root.fullRepresentationItem; retraso: 0 }
}

// Anillo: menú de inicio de Tinta. En el Riel es el botón de inicio; con él o con la tecla Windows (Plasma se la da
// a los widgets que declaran org.kde.plasma.launchermenu, como a Kickoff) se abre una ventana a pantalla completa
// donde las apps salen a lo largo del anillo del reloj lateral (ver Escena.qml y Anillo.js).
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.private.kicker as Kicker
import org.kde.plasma.plasma5support as P5
import org.kde.kirigami as Kirigami
import "comun/Tema.js" as T

PlasmoidItem {
    id: root
    // El botón es el propio widget (sin representación compacta ni desplegable): así Plasma no tiene ninguna ventanita
    // emergente que abrir al pulsar Windows (salía como un recuadro desenfocado junto al Riel).
    preferredRepresentation: fullRepresentation
    activationTogglesExpanded: false
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    Connections { target: Plasmoid; function onActivated() { ventana.toggle() } }

    readonly property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical
    Layout.minimumWidth: vertical ? -1 : height; Layout.preferredWidth: vertical ? -1 : height
    Layout.minimumHeight: vertical ? width : -1; Layout.preferredHeight: vertical ? width : -1

    // Con el Anillo abierto, el Riel (siempre escondido) se queda a la vista por encima de las ventanas; al cerrarlo
    // vuelve a esconderse. Plasma no deja cambiarlo desde el widget: se pide a plasmashell por DBus.
    P5.DataSource { id: ex; engine: "executable"; onNewData: (src) => disconnectSource(src) }
    function verRiel(si) {
        var js = 'panels().forEach(function (p) { if (p.location === "left") p.hiding = "' + (si ? "windowsgobelow" : "autohide") + '" })'
        ex.connectSource("qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript '" + js + "' # " + Date.now())
    }

    // En el Riel: la baldosa de inicio del tema de iconos Tinta, igual que las de las apps
    MouseArea {
        id: boton
        anchors.fill: parent
        hoverEnabled: true
        onClicked: ventana.toggle()
        PlasmaCore.ToolTipArea { anchors.fill: parent; mainText: "Inicio"; subText: "Apps, búsqueda y apagado"; location: Plasmoid.location; active: !ventana.visible }
        Rectangle {   // aro naranja mientras el Anillo está abierto
            anchors.centerIn: parent; width: icono.width + 4; height: width; radius: 14
            color: "transparent"; border.width: 2; border.color: T.acento
            opacity: ventana.visible ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 150 } }
        }
        Kirigami.Icon {
            id: icono
            anchors.centerIn: parent
            width: Math.min(parent.width, parent.height, 48) - 2; height: width   // algo mayor que las apps (42): es el inicio
            source: "start-here-kde-plasma"
            active: boton.containsMouse
            scale: boton.pressed ? 0.9 : boton.containsMouse ? 1.06 : 1
            Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutBack } }
        }
    }

    Kicker.DashboardWindow {
        id: ventana
        title: "tinta-anillo · abierto"   // la columna de minimizadas (KWin) se esconde mientras existe esta ventana
        backgroundColor: "transparent"
        visualParent: boton
        keyEventProxy: escena.campo
        onKeyEscapePressed: escena.cerrar()
        property double abiertoEn: 0
        onVisibleChanged: { root.verRiel(visible); if (visible) { abiertoEn = Date.now(); escena.abrir() } else escena.reiniciar() }
        // Al perder el foco (clic en otra ventana, cambio de escritorio…) se cierra como Kickoff. Pero justo al abrir,
        // el Riel asoma y se lleva el foco un instante: entonces se recupera en vez de cerrar.
        onActiveChanged: if (!active && visible) { if (Date.now() - abiertoEn < 800) requestActivate(); else escena.cerrar() }
        mainItem: Escena {
            id: escena
            applet: root
            onCerrado: ventana.visible = false
        }
    }

    Component.onCompleted: escena.prepararFavoritos(Plasmoid)
}

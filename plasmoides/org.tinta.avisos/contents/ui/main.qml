// Avisos: panel de notificaciones de Tinta. Una tarjeta de cristal alta que entra por la derecha.
// Se abre/cierra con el atajo del applet (Meta+N), al que llama tinta-gesto al arrastrar dos dedos
// desde el borde derecho del touchpad. Esc o pulsar fuera lo cierran.
// Mientras está abierto existe ~/.local/state/tinta-avisos/abierto (tinta-gesto lo mira para el gesto de cerrar).
// Como Cima, el widget no ocupa nada en el escritorio y dibuja su propia ventana flotante.
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5
import org.kde.notificationmanager as NotificationManager
import "comun"
import "comun/Tema.js" as T

PlasmoidItem {
    id: root
    switchWidth: 100000; switchHeight: 100000
    preferredRepresentation: compactRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    toolTipMainText: ""; toolTipSubText: ""
    compactRepresentation: Item { Layout.preferredWidth: 1; Layout.preferredHeight: 1 }
    fullRepresentation: Item {}
    onExpandedChanged: if (root.expanded) { root.expanded = false; root.abierto ? cerrar() : abrir() }

    // ---------- Medidas ----------
    readonly property int ancho: 380
    readonly property int hueco: 14            // separación de los bordes de la pantalla
    readonly property rect pantalla: root.screenGeometry

    property bool abierto: false
    property date ahora: new Date()
    Timer { interval: 30000; running: root.abierto; repeat: true; triggeredOnStart: true; onTriggered: root.ahora = new Date() }

    // ---------- Fichero de estado para tinta-gesto ----------
    P5.DataSource { id: ex; engine: "executable"; onNewData: (src) => disconnectSource(src) }
    readonly property string estado: "$HOME/.local/state/tinta-avisos"
    function marcar(si) {
        ex.connectSource((si ? "mkdir -p " + estado + " && touch " + estado + "/abierto" : "rm -f " + estado + "/abierto")
                         + " # " + Date.now())
    }
    Component.onCompleted: marcar(false)

    function abrir() {
        root.ahora = new Date(); root.abierto = true; marcar(true)
        for (var i = pila.count - 1; i >= 0; i--) { var o = pila.objectAt(i); if (o) o.caducar() }   // ya se ven en el panel
    }
    function cerrar() { if (!root.abierto) return; root.abierto = false; marcar(false) }

    // ---------- Notificaciones de Plasma ----------
    NotificationManager.Notifications {
        id: notis
        showNotifications: true; showJobs: false
        showExpired: true; showDismissed: true
        urgencies: NotificationManager.Notifications.LowUrgency | NotificationManager.Notifications.NormalUrgency
                 | NotificationManager.Notifications.CriticalUrgency
        sortMode: NotificationManager.Notifications.SortByDate
        groupMode: NotificationManager.Notifications.GroupDisabled
    }

    // ---------- Emergentes ----------
    // Las dibuja Tinta (Emergente.qml) en vez de Plasma: el applet de notificaciones de Plasma no está en la bandeja.
    // El servidor de notificaciones lo arranca cualquier modelo de NotificationManager, así que basta con este widget.
    // Filtros como los de Plasma: sus ajustes de «no mostrar emergentes» por app siguen valiendo.
    NotificationManager.Settings { id: ajustes }
    NotificationManager.Notifications {
        id: emergentes
        limit: 4
        showNotifications: true; showJobs: false
        showExpired: false; showDismissed: false; showAddedDuringInhibition: false
        blacklistedDesktopEntries: ajustes.popupBlacklistedApplications
        blacklistedNotifyRcNames: ajustes.popupBlacklistedServices
        urgencies: NotificationManager.Notifications.NormalUrgency | NotificationManager.Notifications.CriticalUrgency
                 | (ajustes.lowPriorityPopups ? NotificationManager.Notifications.LowUrgency : 0)
        sortMode: NotificationManager.Notifications.SortByDate     // la más nueva primero = arriba
        groupMode: NotificationManager.Notifications.GroupDisabled
    }
    // Apiladas desde arriba a la derecha, con la misma separación del borde que el panel.
    function colocarEmergentes() {
        var y = pantalla.y + hueco
        for (var i = 0; i < pila.count; i++) {
            var o = pila.objectAt(i); if (!o) continue
            o.x = pantalla.x + pantalla.width - o.width - hueco; o.y = y
            y += o.height + 10
            o.lista = true
        }
    }
    Instantiator {
        id: pila
        model: emergentes
        delegate: Emergente {
            id: em
            required property int index
            required property var model
            property bool lista: false            // ya colocada: se muestra (si no, asomaría en 0,0)
            readonly property var idx: emergentes.index(index, 0)
            readonly property string notificationId: model.notificationId
            visible: lista && !root.abierto
            app: model.applicationName || ""
            resumen: model.summary || ""
            cuerpo: String(model.body || "")
            icono: model.iconName || model.applicationIconName || ""
            imagen: model.image
            conAccion: !!model.hasDefaultAction
            critica: model.urgency === NotificationManager.Notifications.CriticalUrgency
            acciones: {
                var n = model.actionNames || [], l = model.actionLabels || [], r = []
                for (var i = 0; i < n.length; i++) r.push({ nombre: n[i], etiqueta: l[i] || n[i] })
                return r
            }
            // Tiempo: el que pida la app; si no, el de los ajustes de Plasma (más largo si hay botones). Críticas: no caducan.
            tiempo: critica || model.timeout === 0 ? 0
                  : model.timeout > 0 ? model.timeout
                  : (ajustes.popupTimeout > 0 ? ajustes.popupTimeout : 5000) + (acciones.length ? 3000 : 0)
            onEncimaChanged: if (encima) model.read = true
            onHeightChanged: Qt.callLater(root.colocarEmergentes)
            onWidthChanged: Qt.callLater(root.colocarEmergentes)
            // Al caducar, como Plasma: si es residente o tiene acciones solo se marca (sigue útil en el panel).
            onCaducar: {
                if (model.resident || (acciones.length && !model.transient)) model.expired = true
                else emergentes.expire(idx)
            }
            onCerrar: emergentes.close(idx)
            onPulsar: emergentes.invokeDefaultAction(idx, NotificationManager.Notifications.Close)
            onAccion: (nombre) => emergentes.invokeAction(idx, nombre, NotificationManager.Notifications.Close)
            Component.onCompleted: emergentes.stopTimeout(idx)   // el tiempo lo lleva la tarjeta
        }
        onObjectAdded: (index, object) => {
            Qt.callLater(root.colocarEmergentes)
            emergentes.playSoundHint(emergentes.index(index, 0))
        }
        onObjectRemoved: (index, object) => {
            emergentes.startTimeout(object.notificationId)   // si desaparece por un filtro, que el modelo siga contando
            Qt.callLater(root.colocarEmergentes)
        }
    }

    // ---------- Ventana ----------
    // Cristal real del tema: la ventana usa el fondo de diálogo de Plasma (dialogs/background de Tinta, tinte 0.42)
    // y KWin desenfoca lo que hay detrás según su máscara, igual que los desplegables y el dock.
    readonly property int alto: Math.max(200, pantalla.height - 2 * hueco)
    function colocar() {
        ventana.x = pantalla.x + pantalla.width - ventana.width - hueco
        ventana.y = pantalla.y + hueco
    }
    onPantallaChanged: colocar()
    onAbiertoChanged: if (abierto) Qt.callLater(function () { root.colocar(); ventana.requestActivate(); lienzo.forceActiveFocus() })

    PlasmaCore.Dialog {
        id: ventana
        // El título avisa a KWin (tinta-maximizar aparta las ventanas, tinta-minimizadas esconde su columna).
        title: root.abierto ? "tinta-avisos · abierto" : "tinta-avisos"
        visible: root.abierto
        location: PlasmaCore.Types.Floating   // con RightEdge Plasma quita el borde derecho (esquinas rectas)
        type: PlasmaCore.Dialog.Normal
        flags: Qt.WindowStaysOnTopHint | Qt.FramelessWindowHint
        hideOnWindowDeactivate: false
        onActiveChanged: if (!active) root.cerrar()
        onVisibleChanged: if (visible) root.colocar()
        onWidthChanged: if (visible) root.colocar()

        mainItem: Item {
            id: lienzo
            // El marco del diálogo añade sus márgenes alrededor: así la ventana entera mide ancho × alto.
            width: root.ancho - ventana.margins.left - ventana.margins.right
            height: root.alto - ventana.margins.top - ventana.margins.bottom
            focus: true
            Keys.onEscapePressed: root.cerrar()

            Item {
                id: tarjeta
                anchors.fill: parent   // dentro de los márgenes del marco (18 px, el radio del cristal)

                // Cabecera
                Item {
                    id: cabecera; x: 4; y: -2; width: parent.width - 8; height: 26
                    Row {
                        anchors.verticalCenter: parent.verticalCenter; spacing: 8
                        Text { text: "NOTIFICACIONES"; color: T.suave; font.family: T.fuente; font.pixelSize: 11
                            font.letterSpacing: 1.2; anchors.verticalCenter: parent.verticalCenter }
                        Rectangle {
                            visible: lista.count > 0; anchors.verticalCenter: parent.verticalCenter
                            width: Math.max(18, n.implicitWidth + 10); height: 18; radius: 9; color: T.acento
                            Text { id: n; anchors.centerIn: parent; text: lista.count; color: "white"
                                font.family: T.fuente; font.pixelSize: 10; font.weight: Font.DemiBold }
                        }
                    }
                    Boton {
                        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                        texto: "Limpiar todo"; visible: lista.count > 0
                        onPulsado: { for (var i = notis.count - 1; i >= 0; i--) notis.close(notis.index(i, 0)) }
                    }
                }

                ListView {
                    id: lista
                    width: parent.width
                    anchors.top: cabecera.bottom; anchors.topMargin: 12; anchors.bottom: parent.bottom
                    clip: true; spacing: 8; model: notis
                    boundsBehavior: Flickable.StopAtBounds
                    delegate: Aviso {
                        width: lista.width
                        app: model.applicationName || ""
                        resumen: model.summary || ""
                        cuerpo: String(model.body || "")
                        icono: model.applicationIconName || model.iconName || ""
                        creada: model.created
                        ahora: root.ahora
                        onCerrar: notis.close(notis.index(index, 0))
                    }
                    add: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 180 } }
                    // Si llega otro aviso a mitad de la entrada, el desplazado termina de aparecer (si no, se queda a medias).
                    addDisplaced: Transition { NumberAnimation { property: "opacity"; to: 1; duration: 180 }
                        NumberAnimation { property: "y"; duration: 180; easing.type: Easing.OutCubic } }
                    removeDisplaced: Transition { NumberAnimation { property: "y"; duration: 180; easing.type: Easing.OutCubic } }
                }
                Text {
                    anchors.centerIn: lista; visible: lista.count === 0; text: "Sin notificaciones"
                    color: T.tenue; font.family: T.fuente; font.pixelSize: 12
                }
            }
        }
    }
}

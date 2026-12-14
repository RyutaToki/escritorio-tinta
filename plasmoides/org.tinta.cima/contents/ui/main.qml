// Cima: panel de Tinta que baja desde el centro de arriba de la pantalla.
//   reposo  → nada visible; una franja transparente de 4 px recoge el ratón
//   pestana → al pasar el ratón baja una pestaña con hora, fecha, CPU/RAM y notificaciones
//   abierto → al pulsarla crece el panel con Inicio, Multimedia y Rendimiento
// Todo vive en una única ventana flotante de plasmashell. El widget en sí no ocupa nada (está en el escritorio).
import QtQuick
import QtQuick.Layouts
import Qt.labs.folderlistmodel
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5
import org.kde.taskmanager as TaskManager
import org.kde.notificationmanager as NotificationManager
import "comun"
import "comun/Tema.js" as T
import "Cima.js" as C

PlasmoidItem {
    id: root
    switchWidth: 100000; switchHeight: 100000
    preferredRepresentation: compactRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    toolTipMainText: ""; toolTipSubText: ""
    compactRepresentation: Item { Layout.preferredWidth: 1; Layout.preferredHeight: 1 }
    fullRepresentation: Item {}
    // Atajo global del applet (Meta+C): abre o cierra el panel
    onExpandedChanged: if (root.expanded) { root.expanded = false; root.estado === "abierto" ? cerrar() : abrir() }

    property string estado: "reposo"           // reposo | pestana | abierto
    property string seccion: "inicio"          // inicio | multimedia | rendimiento
    property date ahora: new Date()
    Timer { interval: 5000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.ahora = new Date() }

    // ---------- Medidas ----------
    readonly property int margen: 28           // aire alrededor para la sombra
    readonly property int anchoZona: 420
    readonly property int altoZona: 4
    readonly property int altoPestana: 46
    readonly property int anchoPanel: 720
    readonly property int altoPanel: 440
    readonly property rect pantalla: root.screenGeometry

    // ---------- Órdenes de consola ----------
    P5.DataSource {
        id: ex; engine: "executable"
        onNewData: (src, data) => { root.salida(src, data["stdout"] || ""); disconnectSource(src) }
    }
    signal salida(string orden, string texto)
    function orden(o) { ex.connectSource(o + " # " + Date.now()) }
    function citar(t) { return "'" + String(t).replace(/'/g, "'\\''") + "'" }

    // ---------- Notificaciones (las de Plasma; las usan la pestaña y Inicio) ----------
    NotificationManager.Notifications {
        id: notificaciones
        showNotifications: true; showJobs: false
        showExpired: true; showDismissed: true
        urgencies: NotificationManager.Notifications.LowUrgency | NotificationManager.Notifications.NormalUrgency
                 | NotificationManager.Notifications.CriticalUrgency   // sin esto el modelo no deja pasar ninguna
        sortMode: NotificationManager.Notifications.SortByDate
        groupMode: NotificationManager.Notifications.GroupDisabled
    }
    readonly property var notis: notificaciones

    // ---------- Pantalla completa y apagado: no se enseña nada ----------
    TaskManager.TasksModel {
        id: tareas
        filterByScreen: true; screenGeometry: root.pantalla
        onActiveTaskChanged: root.revisarCompleta()
        onDataChanged: root.revisarCompleta()
    }
    property bool completa: false
    function revisarCompleta() {
        var i = tareas.activeTask
        root.completa = !!(i && i.valid && tareas.data(i, TaskManager.AbstractTasksModel.IsFullScreen))
    }
    onCompletaChanged: if (completa) { cerrar(); root.estado = "reposo" }

    // Marca de la despedida (tinta-despedida / cierre-al-apagar): con "1" o "2" la ventana se oculta, porque una
    // ventana flotante de plasmashell que siga abierta para el apagado («No se han cerrado: Plasma»).
    readonly property string archivoApagado: "/run/user/1000/tinta-apagando"
    property bool apagando: false
    function leerApagado() {
        var x = new XMLHttpRequest()
        x.onreadystatechange = function () {
            if (x.readyState === XMLHttpRequest.DONE) root.apagando = Number((x.responseText || "").trim()) >= 1
        }
        try { x.open("GET", "file://" + root.archivoApagado); x.send() } catch (e) {}
    }
    // Se vigila la carpeta (inotify) y solo mientras la marca existe se lee su contenido cada segundo.
    FolderListModel { id: vigiaApagado; folder: "file:///run/user/1000"; nameFilters: ["tinta-apagando"]; showDirs: false
        onCountChanged: if (count > 0) root.leerApagado(); else root.apagando = false }
    Timer { interval: 1000; running: vigiaApagado.count > 0; repeat: true; onTriggered: root.leerApagado() }

    property bool arrancada: false
    Timer { interval: 1500; running: true; onTriggered: { root.arrancada = true; root.colocar() } }
    readonly property bool mostrar: arrancada && !apagando && !completa

    // ---------- Estados ----------
    function verPestana() { if (root.estado === "reposo" && root.mostrar) root.estado = "pestana" }
    function abrir() { if (!root.mostrar) return; ocultar.stop(); root.estado = "abierto" }
    function cerrar() { if (root.estado === "abierto") root.estado = "reposo" }
    Timer { id: ocultar; interval: 600; onTriggered: if (root.estado === "pestana") root.estado = "reposo" }

    // Tamaño del contenido visible (la lámina de cristal) en cada estado
    readonly property size objetivo: estado === "abierto" ? Qt.size(anchoPanel, altoPanel)
                                   : estado === "pestana" ? Qt.size(Math.max(anchoZona, pestana.implicitWidth + 40), altoPestana)
                                   : Qt.size(anchoZona, 0)
    // La ventana crece antes de animar y encoge cuando la animación ha terminado (sin redimensionar en cada fotograma)
    property size tamVentana: Qt.size(anchoZona, altoZona)
    onObjetivoChanged: {
        var w = objetivo.width + 2 * margen, h = objetivo.height > 0 ? objetivo.height + margen : altoZona
        if (w >= tamVentana.width && h >= tamVentana.height) { encoger.stop(); tamVentana = Qt.size(w, h); colocar() }
        else encoger.restart()
    }
    Timer {
        id: encoger; interval: 420
        onTriggered: {
            var o = root.objetivo
            root.tamVentana = Qt.size(o.width + 2 * root.margen, o.height > 0 ? o.height + root.margen : root.altoZona)
            root.colocar()
        }
    }
    property point posVentana: Qt.point(0, 0)   // respecto a la pantalla (para el cristal)
    function colocar() {
        var x = Math.round(pantalla.x + pantalla.width / 2 - tamVentana.width / 2)
        ventana.x = x; ventana.y = pantalla.y
        posVentana = Qt.point(x - pantalla.x, 0)
    }
    onPantallaChanged: colocar()
    onEstadoChanged: if (estado === "abierto") Qt.callLater(function () { ventana.requestActivate(); lienzo.forceActiveFocus() })

    PlasmaCore.Dialog {
        id: ventana
        visible: root.mostrar
        location: PlasmaCore.Types.Floating
        type: PlasmaCore.Dialog.Normal
        backgroundHints: PlasmaCore.Dialog.NoBackground
        color: "transparent"
        flags: Qt.WindowStaysOnTopHint | Qt.FramelessWindowHint
        hideOnWindowDeactivate: false
        onActiveChanged: if (!active && root.estado === "abierto") root.cerrar()
        onVisibleChanged: if (visible) root.colocar()

        mainItem: Item {
            id: lienzo
            width: root.tamVentana.width; height: root.tamVentana.height
            focus: true
            Keys.onEscapePressed: root.cerrar()

            // Recoge el ratón en reposo y mientras se ve la pestaña
            MouseArea {
                id: raton
                anchors.fill: parent; hoverEnabled: true
                acceptedButtons: root.estado === "abierto" ? Qt.NoButton : Qt.LeftButton
                cursorShape: root.estado === "pestana" ? Qt.PointingHandCursor : Qt.ArrowCursor
                onEntered: { ocultar.stop(); root.verPestana() }
                onExited: if (root.estado === "pestana") ocultar.restart()
                onClicked: if (root.estado === "pestana") root.abrir()
            }

            // La lámina de cristal: sube por encima del borde para que solo se vean redondeadas las esquinas de abajo
            Item {
                id: lamina
                property real w: root.objetivo.width
                property real h: root.objetivo.height
                Behavior on w { NumberAnimation { duration: 380; easing.type: Easing.OutBack; easing.overshoot: 0.8 } }
                Behavior on h { NumberAnimation { duration: 400; easing.type: Easing.OutBack; easing.overshoot: 0.9 } }
                x: Math.round((lienzo.width - w) / 2); y: -T.radio
                width: w; height: h + T.radio
                visible: h > 0.5
                // Sin recorte aquí: si no, la sombra del cristal se corta en el rectángulo y oscurece las esquinas.

                Cristal {
                    anchors.fill: parent; radio: T.radio
                    tinte: Qt.rgba(14 / 255, 13 / 255, 16 / 255, 0.78)   // más oscuro que los widgets: va sobre ventanas
                    origen: root.posVentana   // pos (dentro de la ventana) ya cuenta la lámina
                    pantalla: Qt.size(root.pantalla.width, root.pantalla.height)
                    moviendo: lamina.w !== root.objetivo.width || lamina.h !== root.objetivo.height
                }

                Item {
                    id: recorte; anchors.fill: parent; clip: true   // el contenido no asoma mientras la lámina crece
                Pestana {
                    id: pestana; cima: root
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: T.radio + (root.altoPestana - height) / 2
                    opacity: root.estado === "pestana" ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 160 } }
                    visible: opacity > 0
                }

                Item {
                    id: panel
                    x: 18; y: T.radio + 14
                    width: root.anchoPanel - 36; height: root.altoPanel - 30
                    opacity: root.estado === "abierto" && lamina.h > root.altoPanel * 0.6 ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                    visible: opacity > 0

                    // Cabecera: hora · pestañas · fecha
                    Item {
                        id: cabecera; width: parent.width; height: 30
                        Text { anchors.verticalCenter: parent.verticalCenter
                            text: Qt.formatTime(root.ahora, "HH:mm"); color: T.texto
                            font.family: T.reloj; font.pixelSize: 19; font.weight: Font.DemiBold }
                        Row {
                            anchors.centerIn: parent; spacing: 6
                            Repeater {
                                model: [["inicio", "Inicio"], ["multimedia", "Multimedia"], ["rendimiento", "Rendimiento"]]
                                Rectangle {
                                    readonly property bool activa: root.seccion === modelData[0]
                                    width: et.implicitWidth + 28; height: 26; radius: 13
                                    color: activa ? T.acento : sobre.containsMouse ? Qt.rgba(1, 1, 1, 0.08) : "transparent"
                                    Behavior on color { ColorAnimation { duration: 150 } }
                                    Text { id: et; anchors.centerIn: parent; text: modelData[1]
                                        color: parent.activa ? "#111" : T.suave; font.family: T.fuente; font.pixelSize: 13
                                        font.weight: parent.activa ? Font.DemiBold : Font.Normal }
                                    MouseArea { id: sobre; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                        onClicked: root.seccion = modelData[0] }
                                }
                            }
                        }
                        Text { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                            text: C.fechaLarga(root.ahora); color: T.suave; font.family: T.fuente; font.pixelSize: 12 }
                    }

                    Item {
                        id: cuerpo
                        anchors.top: cabecera.bottom; anchors.topMargin: 14
                        width: parent.width; anchors.bottom: parent.bottom
                        Inicio { anchors.fill: parent; visible: root.seccion === "inicio"; cima: root }
                        Multimedia { anchors.fill: parent; visible: root.seccion === "multimedia"; cima: root }
                        Rendimiento { anchors.fill: parent; visible: root.seccion === "rendimiento"; cima: root }
                    }
                }
                }
            }
        }
    }
}

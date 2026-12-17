// Dock de Tinta: lanzadores fijados y ventanas abiertas (modelo de tareas de KDE), agrupadas por aplicación. Sirve en
// panel horizontal y en vertical (el Riel, a la izquierda).
// Mientras una app arranca, una estela naranja recorre el dibujo de su icono (la carpeta, el globo…) en vez del
// círculo de carga de Plasma. Publica la posición de cada icono para que KWin minimice hacia él (lámpara mágica).
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.extras as PlasmaExtras
import org.kde.kirigami as Kirigami
import org.kde.taskmanager as TaskManager
import "comun/Tema.js" as T

PlasmoidItem {
    id: root
    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    Plasmoid.constraintHints: Plasmoid.CanFillArea

    // Dibujo de cada icono (mismo lienzo 48×48 que tema/construir-iconos.py) para la estela de carga.
    readonly property var trazos: ({
        "org.kde.dolphin": "M14 18.5a2.5 2.5 0 0 1 2.5-2.5h4.6l2.4 2.6h8a2.5 2.5 0 0 1 2.5 2.5v8.4a2.5 2.5 0 0 1-2.5 2.5h-15A2.5 2.5 0 0 1 14 29.5z",
        "firefox": "M33.5 24a9.5 9.5 0 1 1-19 0a9.5 9.5 0 1 1 19 0M28 24a4 9.5 0 1 1-8 0a4 9.5 0 1 1 8 0M14.5 24h19",
        "tinta-claude": "M24 14.5c.8 5.4 4.1 8.7 9.5 9.5-5.4.8-8.7 4.1-9.5 9.5-.8-5.4-4.1-8.7-9.5-9.5 5.4-.8 8.7-4.1 9.5-9.5z",
        "steam": "M17.5 19h13a4 4 0 0 1 4 4v2a4 4 0 0 1-4 4h-13a4 4 0 0 1-4-4v-2a4 4 0 0 1 4-4zM18 24h4.5",
        "com.github.th-ch.youtube-music": "M21 30.5V17.5l10-2.5v13M21.1 30.5a2.6 2.6 0 1 1-5.2 0a2.6 2.6 0 1 1 5.2 0M31.1 28a2.6 2.6 0 1 1-5.2 0a2.6 2.6 0 1 1 5.2 0",
        "org.kde.konsole": "M16 19.5l4.5 4.5-4.5 4.5M24.5 29h7"
    })
    readonly property var alias: ({ "dolphin": "org.kde.dolphin", "konsole": "org.kde.konsole", "pear-desktop": "com.github.th-ch.youtube-music",
                                    "youtube-music": "com.github.th-ch.youtube-music", "Navigator": "firefox", "steamwebhelper": "steam" })
    readonly property string borde: "M14.5 1.5h19a13 13 0 0 1 13 13v19a13 13 0 0 1-13 13h-19a13 13 0 0 1-13-13v-19a13 13 0 0 1 13-13z"
    function normal(id) { id = String(id || "").replace(/\.desktop$/, ""); return alias[id] || id }
    function trazoDe(id) { return trazos[normal(id)] || borde }

    // ---- Apps con icono en el dock (id → nº de filas), para saber si un arranque ya tiene dónde pintarse
    property var presentes: ({})
    function anotar(id, d) { id = normal(id); if (!id) return; var c = Object.assign({}, presentes); c[id] = (c[id] || 0) + d
        if (c[id] <= 0) delete c[id]; presentes = c }

    // ---- Apps arrancando: id → hora de inicio. Se borra al aparecer su ventana, al acabar el aviso de arranque o a los 12 s.
    property var cargando: ({})
    function empezar(id) { id = normal(id); if (!id) return; var c = Object.assign({}, cargando); c[id] = Date.now(); cargando = c }
    // Lanzadores cuya ventana es de otra app (Claude abre una consola): acaban cuando aparece una ventana de esa app.
    readonly property var vinculos: ({ "tinta-claude": "org.kde.konsole" })
    function terminar(id) {
        id = normal(id)
        for (var v in vinculos) if (vinculos[v] === id && (v in cargando)) terminar(v)
        if (!(id in cargando)) return
        var falta = 700 - (Date.now() - cargando[id])            // que la estela se vea al menos una vuelta parcial
        if (falta > 0) { fin.createObject(root, { appId: id, interval: falta }); return }
        var c = Object.assign({}, cargando); delete c[id]; cargando = c
    }
    Component { id: fin; Timer { property string appId; running: true; onTriggered: { root.terminar(appId); destroy() } } }
    Timer { interval: 1000; repeat: true; running: Object.keys(root.cargando).length > 0
        onTriggered: { var c = {}, ahora = Date.now(), cambio = false
            for (var k in root.cargando) { if (ahora - root.cargando[k] < 10000) c[k] = root.cargando[k]; else cambio = true }
            if (cambio) root.cargando = c } }

    TaskManager.VirtualDesktopInfo { id: escritorios }
    TaskManager.ActivityInfo { id: actividades }
    TaskManager.TasksModel {
        id: tareas
        groupMode: TaskManager.TasksModel.GroupApplications
        groupInline: false
        sortMode: TaskManager.TasksModel.SortManual
        launchInPlace: true
        separateLaunchers: false
        hideActivatedLaunchers: true
        filterByScreen: false
        filterByVirtualDesktop: true
        filterByActivity: true
        virtualDesktop: escritorios.currentDesktop
        activity: actividades.currentActivity
        launcherList: Plasmoid.configuration.launchers
        onLauncherListChanged: if (Plasmoid.configuration.launchers.join() !== launcherList.join()) Plasmoid.configuration.launchers = launcherList
    }

    // En el Riel (panel vertical a la izquierda) los iconos van en columna y el punto al lado del borde de la pantalla.
    readonly property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical
    readonly property real lado: vertical ? 42 : Math.max(24, Math.min(root.height, 64) - 10)   // tamaño de cada icono (42 en el Riel)
    Layout.minimumWidth: vertical ? -1 : fila.implicitWidth; Layout.preferredWidth: vertical ? -1 : fila.implicitWidth
    Layout.maximumWidth: vertical ? -1 : fila.implicitWidth
    Layout.minimumHeight: vertical ? fila.implicitHeight : -1; Layout.preferredHeight: vertical ? fila.implicitHeight : -1
    Layout.maximumHeight: vertical ? fila.implicitHeight : -1
    Layout.fillHeight: !vertical; Layout.fillWidth: vertical

    Grid {
        id: fila
        anchors.centerIn: parent
        columns: root.vertical ? 1 : -1; rows: root.vertical ? -1 : 1
        spacing: root.vertical ? 8 : 4
        Repeater {
            model: tareas
            delegate: Item {
                id: tarea
                required property var model
                required property int index
                readonly property bool arranque: model.IsStartup === true
                readonly property string appId: model.AppId || ""
                readonly property var indice: tareas.makeModelIndex(index)
                // Los avisos de arranque no ocupan sitio: solo encienden la estela del icono de su app.
                visible: !arranque || solo
                width: root.vertical ? root.width : visible ? root.lado + 6 : 0
                height: root.vertical ? (visible ? root.lado : 0) : root.height
                // Riel: la app activa va en baldosa naranja, como la opción elegida de la maqueta
                Rectangle {
                    visible: root.vertical
                    anchors.centerIn: parent; width: root.lado; height: root.lado; radius: 12
                    color: T.acento; opacity: tarea.model.IsActive ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 200 } }
                }

                Component.onCompleted: { if (arranque) root.empezar(appId); else { root.anotar(appId, 1); if (model.IsWindow) root.terminar(appId) } publicar() }
                Component.onDestruction: if (arranque) root.terminar(appId); else root.anotar(appId, -1)
                readonly property bool esVentana: model.IsWindow === true
                onEsVentanaChanged: if (esVentana) root.terminar(appId)
                property int hijos: model.ChildCount || 0
                onHijosChanged: if (hijos > 0) root.terminar(appId)       // otra ventana más de la misma app
                // Un arranque de una app que aún no está en el dock sí se enseña (con la estela por el borde del icono).
                readonly property bool solo: arranque && !(root.normal(appId) in root.presentes)

                function publicar() {
                    if (arranque || !model.IsWindow) return
                    var g = tarea.mapToGlobal(0, 0)
                    tareas.requestPublishDelegateGeometry(indice, Qt.rect(g.x, g.y, width, height), tarea)
                }
                onXChanged: Qt.callLater(publicar); onYChanged: Qt.callLater(publicar)
                Timer { interval: 3000; running: true; repeat: true; onTriggered: tarea.publicar() }

                Kirigami.Icon {
                    id: icono
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: root.vertical ? 0 : -2
                    width: root.lado; height: root.lado
                    source: tarea.model.decoration
                    active: zona.containsMouse
                    scale: zona.pressed ? 0.9 : zona.containsMouse ? 1.06 : 1
                    Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutBack } }
                    opacity: tarea.model.IsMinimized ? 0.6 : 1
                    Estela {
                        anchors.fill: parent
                        trazo: root.trazoDe(tarea.appId || tarea.model.LauncherUrlWithoutIcon)
                        activa: (!tarea.arranque || tarea.solo) && (root.normal(tarea.appId) in root.cargando)
                    }
                }
                // Punto: abierta (crema) / activa (naranja). Abajo en el dock horizontal, a la izquierda en el Riel.
                Rectangle {
                    readonly property real largo: tarea.model.IsActive ? 10 : 4
                    x: root.vertical ? (parent.width - root.lado) / 2 - 7 : (parent.width - width) / 2
                    y: root.vertical ? (parent.height - height) / 2 : parent.height - height - 1
                    width: root.vertical ? 4 : largo; height: root.vertical ? largo : 4; radius: 2
                    color: tarea.model.IsActive ? T.acento : T.texto
                    opacity: tarea.model.IsWindow && !tarea.model.IsLauncher ? (tarea.model.IsActive ? 1 : 0.7) : 0
                    Behavior on width { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                    Behavior on height { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                    Behavior on opacity { NumberAnimation { duration: 200 } }
                }
                // Burbuja de Plasma (cristal del tema, por encima del dock) en vez del ToolTip negro de Qt
                PlasmaCore.ToolTipArea {
                    anchors.fill: parent
                    location: Plasmoid.location
                    active: !menu.abierto
                    mainText: tarea.model.AppName || tarea.model.display || ""
                    subText: (tarea.model.ChildCount || 0) > 1 ? tarea.model.ChildCount + " ventanas"
                           : tarea.model.IsWindow && tarea.model.display !== tarea.model.AppName ? (tarea.model.display || "") : ""
                MouseArea {
                    id: zona
                    anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                    // Se mira al pulsar: al soltar la ventana puede haber perdido ya el foco y el clic la volvía a activar
                    property bool eraActiva: false
                    onPressed: eraActiva = tarea.model.IsActive === true
                    onClicked: (m) => {
                        if (m.button === Qt.RightButton) { menu.abrir(tarea); return }
                        if (m.button === Qt.MiddleButton) { root.empezar(tarea.appId); tareas.requestNewInstance(tarea.indice); return }
                        if (tarea.model.IsLauncher) { root.empezar(tarea.appId || tarea.model.LauncherUrlWithoutIcon.toString().split("/").pop())
                            tareas.requestActivate(tarea.indice); return }
                        var n = tarea.model.ChildCount || 0
                        if (n > 1) {   // grupo: va pasando por sus ventanas
                            var act = -1
                            for (var i = 0; i < n; i++) if (tareas.data(tareas.makeModelIndex(tarea.index, i), TaskManager.AbstractTasksModel.IsActive)) act = i
                            tareas.requestActivate(tareas.makeModelIndex(tarea.index, (act + 1) % n))
                        } else if (zona.eraActiva || tarea.model.IsActive) tareas.requestToggleMinimized(tarea.indice)
                        else tareas.requestActivate(tarea.indice)
                    }
                }
                }
            }
        }
    }

    // ---- Menú contextual ----
    PlasmaExtras.Menu {
        id: menu
        property Item de: null
        property bool abierto: false
        function abrir(t) { de = t; visualParent = t; abierto = true; openRelative() }
        onStatusChanged: if (status === PlasmaExtras.Menu.Closed) abierto = false
        PlasmaExtras.MenuItem { text: "Nueva ventana"; icon: "window-new"
            onClicked: if (menu.de) { root.empezar(menu.de.appId); tareas.requestNewInstance(menu.de.indice) } }
        PlasmaExtras.MenuItem {
            readonly property bool fijada: menu.de ? tareas.launcherPosition(menu.de.model.LauncherUrlWithoutIcon) !== -1 : false
            text: fijada ? "Quitar del dock" : "Fijar en el dock"; icon: fijada ? "window-unpin" : "window-pin"
            onClicked: if (menu.de) { var u = menu.de.model.LauncherUrlWithoutIcon
                if (fijada) tareas.requestRemoveLauncher(u); else tareas.requestAddLauncher(u) } }
        PlasmaExtras.MenuItem { text: "Cerrar"; icon: "window-close"; visible: menu.de ? menu.de.model.IsWindow === true : false
            onClicked: if (menu.de) tareas.requestClose(menu.de.indice) }
    }
}

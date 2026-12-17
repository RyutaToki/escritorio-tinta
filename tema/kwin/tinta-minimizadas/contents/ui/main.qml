// Tinta · Minimizadas a la izquierda
// Como el Organizador visual de macOS: cada ventana que minimizas aparece como una miniatura en vivo,
// ligeramente girada, en una columna en el borde izquierdo. Clic = vuelve al frente; clic central = cerrar.
// Flota siempre por encima de las ventanas; se aparta ante algo a pantalla completa (un vídeo, un juego) o ante una
// ventana colocada a mano sobre la franja izquierda, y entonces tocar el borde izquierdo con el ratón la hace asomar.
// Windows+X la desactiva: entonces está siempre escondida y solo sale arrastrando 2 dedos desde el borde izquierdo del
// touchpad hacia dentro (2 dedos hacia la izquierda, o recuperar una ventana, la esconden). Otra vez Windows+X la reactiva.
import QtQuick
import QtQuick.Window as QW
import QtQuick.Effects
import org.kde.kirigami as Kirigami
import org.kde.kwin

Item {
    id: raiz

    // ── Medidas y paleta (las de Tinta: tema/../plasmoides/_comun/Tema.js) ──
    // Todas las tarjetas iguales, 240×170 (como la de una ventana casi cuadrada): la miniatura se encaja
    // dentro con su forma y el fondo oscuro de la tarjeta rellena el resto. Copiado en tinta-minimizar.
    readonly property int anchoMax: 240
    readonly property int altoMax: 170
    function medidas(p) { return { w: anchoMax, h: altoMax } }
    readonly property int separacion: 24
    readonly property int margen: 14          // distancia al borde de la pantalla
    readonly property int maxTarjetas: 40
    readonly property int relleno: 20         // aire arriba y abajo de la lista (sombras, zoom al pasar)
    // La columna ocupa el lado izquierdo de arriba abajo (el rendimiento vive en la columna derecha). Si no
    // caben todas, la lista se desplaza con la rueda del ratón. Copiado en tinta-minimizar.
    readonly property int arriba: 16
    readonly property int abajo: 16
    readonly property int zonaY: area.y + arriba
    readonly property int zonaAlto: area.height - arriba - abajo
    function proporcionDe(w) {
        return w && w.frameGeometry.width > 0 ? w.frameGeometry.height / w.frameGeometry.width : 0.62
    }
    readonly property color texto: "#f3efe9"
    readonly property color acento: "#e2582c"

    // ── Estado ──
    property var mapa: ({})        // internalId → ventana
    property var cuando: ({})      // internalId → momento en que se minimizó (más reciente arriba)
    property var recien: ({})      // internalId → cuándo entró su tarjeta (solo esas hacen la animación de llegada)
    property bool ocupado: false   // hay una ventana a pantalla completa en este escritorio
    property bool asomado: false   // el ratón ha tocado el borde izquierdo
    property bool avisos: false    // el panel de avisos o el Anillo están abiertos: la columna se esconde (ver vigilarAvisos)
    property bool siempre: true    // Windows+X: activada (como siempre) o desactivada (solo con el gesto)
    property bool gesto: false     // desactivada y sacada con el gesto de 2 dedos
    readonly property bool mostrar: modelo.count > 0 && !avisos && (siempre ? (!ocupado || asomado) : gesto)

    ShortcutHandler {
        name: "Tinta minimizadas: activar o desactivar"
        text: "Activar o desactivar la columna de ventanas minimizadas"
        sequence: "Meta+X"
        onActivated: {
            raiz.siempre = !raiz.siempre
            raiz.gesto = false; raiz.asomado = false
            aviso.arguments = ["window-minimize", raiz.siempre ? "Minimizadas a la vista"
                                                                : "Minimizadas escondidas · 2 dedos desde el borde izquierdo"]
            aviso.call()
            zonaMax.arguments = [raiz.siempre ? "Tinta maximizar: respetar la columna" : "Tinta maximizar: todo el ancho"]
            zonaMax.call()
        }
    }
    // Las maximizadas (tinta-maximizar) solo dejan el hueco de la columna cuando está activada
    DBusCall { id: zonaMax; service: "org.kde.kglobalaccel"; path: "/component/kwin"; dbusInterface: "org.kde.kglobalaccel.Component"; method: "invokeShortcut" }
    DBusCall { id: aviso; service: "org.kde.plasmashell"; path: "/org/kde/osdService"; dbusInterface: "org.kde.osdService"; method: "showText" }
    // Sin tecla: los invoca bin/tinta-gesto (2 dedos desde el borde izquierdo del touchpad hacia dentro / hacia la
    // izquierda). KWin solo reconoce gestos de 3 o más dedos; los de 2 son desplazamiento.
    ShortcutHandler {
        name: "Tinta minimizadas: mostrar (gesto)"
        text: "Sacar la columna de minimizadas (gesto de 2 dedos)"
        sequence: ""
        onActivated: if (!raiz.siempre) raiz.gesto = true
    }
    ShortcutHandler {
        name: "Tinta minimizadas: esconder (gesto)"
        text: "Esconder la columna de minimizadas (gesto de 2 dedos)"
        sequence: ""
        onActivated: raiz.gesto = false
    }
    property rect area: Workspace.clientArea(KWin.MaximizeArea, Workspace.activeScreen, Workspace.currentDesktop)

    ListModel { id: modelo }      // { uid }

    function enEsteEscritorio(w) {
        if (!w.onAllDesktops) {
            var esta = false
            for (var i = 0; i < w.desktops.length; i++)
                if (w.desktops[i].id === Workspace.currentDesktop.id) { esta = true; break }
            if (!esta) return false
        }
        return w.activities.length === 0 || w.activities.indexOf(Workspace.currentActivity) >= 0
    }
    function candidata(w) {
        return w && w.normalWindow && !w.skipTaskbar && !w.deleted
    }

    // Recalcula qué tarjetas hay y en qué orden, tocando el modelo lo justo (las miniaturas no se recrean).
    function refrescar() {
        area = Workspace.clientArea(KWin.MaximizeArea, Workspace.activeScreen, Workspace.currentDesktop)
        var nuevas = [], ventanas = Workspace.windows, m = {}
        for (var i = 0; i < ventanas.length; i++) {
            var w = ventanas[i]
            if (!candidata(w)) continue
            var id = w.internalId.toString()
            m[id] = w
            if (w.minimized && enEsteEscritorio(w)) nuevas.push(id)
        }
        nuevas.sort(function (a, b) { return (cuando[b] || 0) - (cuando[a] || 0) })
        nuevas = nuevas.slice(0, maxTarjetas)
        var nueva = false
        mapa = m
        for (var j = modelo.count - 1; j >= 0; j--)
            if (nuevas.indexOf(modelo.get(j).uid) < 0) modelo.remove(j)
        for (var k = 0; k < nuevas.length; k++) {
            var donde = -1
            for (var n = 0; n < modelo.count; n++) if (modelo.get(n).uid === nuevas[k]) { donde = n; break }
            if (donde < 0) { modelo.insert(k, { uid: nuevas[k] }); recien[nuevas[k]] = Date.now(); if (k === 0) nueva = true }
            else if (donde !== k) modelo.move(donde, k, 1)
        }
        // Una recién minimizada entra arriba: la lista vuelve al principio para que se vea llegar.
        if (nueva) Qt.callLater(function () { if (raiz.lista) raiz.lista.contentY = raiz.lista.originY - raiz.lista.topMargin })
        tapado.restart()
    }

    // ¿Hay algo encima de la columna? Se aparta si una ventana está a pantalla completa o si se ha colocado a mano
    // dentro de la franja reservada de la izquierda (las maximizadas empiezan justo después, ver tinta-maximizar).
    readonly property int reservado: 189      // copiado de IZQ en tinta-maximizar
    function invade(w) {
        var g = w.frameGeometry
        return g.x < area.x + reservado - 4 && g.x + g.width > area.x
    }
    function calcularTapado() {
        var pila = Workspace.windows, t = false
        for (var i = 0; i < pila.length && !t; i++) {
            var w = pila[i]
            if (candidata(w) && !w.minimized && enEsteEscritorio(w) && (w.fullScreen || invade(w))) t = true
        }
        ocupado = t
    }
    Timer { id: tapado; interval: 60; onTriggered: raiz.calcularTapado() }
    Timer { id: retirar; interval: 450; onTriggered: raiz.asomado = false }

    // KWin gestiona la franja como una ventana más: siempre encima y fuera del dock, Alt+Tab y paginador.
    function fijarFranja(w) {
        if (!w || w.caption !== "tinta-minimizadas") return false
        w.keepAbove = true; w.skipTaskbar = true; w.skipSwitcher = true; w.skipPager = true
        return true
    }
    // El panel de avisos (org.tinta.avisos) se titula «tinta-avisos · abierto» mientras está abierto; la ventana del
    // Anillo (org.tinta.anillo, menú de inicio) se titula «tinta-anillo · abierto» y solo existe mientras se ve.
    function esPanelTinta(w) { return w.caption.indexOf("tinta-avisos") === 0 || w.caption.indexOf("tinta-anillo") === 0 }
    // Se mira cualquier panel abierto, no solo el último que cambió: el de avisos se renueva a veces (p. ej. al
    // asomar el Riel) y no debe destapar la columna mientras el Anillo sigue abierto.
    function mirarAvisos() {
        var pila = Workspace.windows, abierto = false
        for (var i = 0; i < pila.length && !abierto; i++)
            if (!pila[i].deleted && esPanelTinta(pila[i]) && pila[i].caption.indexOf("abierto") > 0) abierto = true
        avisos = abierto
        if (avisos) asomado = false
    }
    function vigilarAvisos(w) {
        w.captionChanged.connect(function () { if (raiz.esPanelTinta(w)) raiz.mirarAvisos() })
        if (esPanelTinta(w)) mirarAvisos()
    }
    function vigilar(w) {
        vigilarAvisos(w)
        if (fijarFranja(w)) return
        if (!candidata(w)) return
        w.minimizedChanged.connect(function () {
            if (w.minimized) raiz.cuando[w.internalId.toString()] = Date.now()
            raiz.refrescar()
        })
        w.fullScreenChanged.connect(function () { tapado.restart() })
        w.frameGeometryChanged.connect(function () { tapado.restart() })
        w.desktopsChanged.connect(raiz.refrescar)
    }

    Connections {
        target: Workspace
        function onWindowAdded(w) { raiz.vigilar(w); Qt.callLater(raiz.refrescar) }
        function onWindowRemoved(w) {
            if (raiz.esPanelTinta(w)) Qt.callLater(raiz.mirarAvisos)
            Qt.callLater(raiz.refrescar)
        }
        function onCurrentDesktopChanged() { raiz.refrescar() }
        function onCurrentActivityChanged() { raiz.refrescar() }
        function onWindowActivated() { tapado.restart() }
        function onScreensChanged() { raiz.refrescar() }
    }
    // El borde izquierdo solo importa con la columna apartada: así no se ejecuta JS en cada movimiento del ratón.
    Connections {
        target: Workspace
        enabled: raiz.siempre && (raiz.ocupado || raiz.asomado)
        function onCursorPosChanged() {
            var p = Workspace.cursorPos
            var f = raiz.franja
            if (!f) return
            // Asoma al tocar el borde izquierdo de la pantalla (por fuera del Riel, que flota separado del borde)
            var borde = Workspace.activeScreen ? Workspace.activeScreen.geometry.x : raiz.area.x
            if (p.x <= borde + 1 && p.y >= f.y && p.y <= f.y + f.height) {
                retirar.stop(); raiz.asomado = true
            } else if (raiz.asomado) {
                if (p.x > raiz.area.x + f.width + 24) { if (!retirar.running) retirar.start() }
                else retirar.stop()
            }
        }
    }

    Component.onCompleted: {
        var ventanas = Workspace.windows
        for (var i = 0; i < ventanas.length; i++) {
            vigilar(ventanas[i])
            if (ventanas[i].minimized) cuando[ventanas[i].internalId.toString()] = i
        }
        refrescar()
    }

    // ── La franja ──
    // La ventana nunca cambia de alto: si una ventana interna de KWin crece, Qt sigue pintando solo el tamaño
    // con el que nació (las tarjetas de abajo no se ven). Cuando hace falta otro alto, se crea de nuevo.
    readonly property int altoFranja: Math.max(1, Math.min(modelo.count * altoMax + Math.max(0, modelo.count - 1) * separacion
                                                           + 2 * relleno, zonaAlto))
    property int altoCreado: altoFranja
    readonly property var franja: creador.object
    readonly property var lista: franja ? franja.lista : null
    onAltoFranjaChanged: Qt.callLater(recrear)
    function recrear() {
        if (altoCreado === altoFranja) return
        creador.active = false
        altoCreado = altoFranja
        creador.active = true
    }
    Instantiator {
        id: creador
        delegate: ventanaFranja
    }

    Component {
        id: ventanaFranja
    QW.Window {   // «Window» a secas es la clase de ventana de KWin
        id: franja
        property alias lista: lista
        title: "tinta-minimizadas"
        flags: Qt.BypassWindowManagerHint | Qt.FramelessWindowHint | Qt.WindowDoesNotAcceptFocus | Qt.WindowStaysOnTopHint
        color: "transparent"
        transientParent: null    // sin esto Qt espera a que «se muestre» el Item raíz, que nunca es visible
        width: raiz.anchoMax + raiz.margen + 40
        height: raiz.altoCreado
        x: raiz.area.x
        y: raiz.zonaY + Math.round((raiz.zonaAlto - height) / 2)
        // Se mantiene visible mientras dura la animación de salida.
        visible: raiz.mostrar || contenido.x > -contenido.width + 1
        onHeightChanged: tapado.restart()

        Item {
            id: contenido
            width: franja.width; height: franja.height
            x: raiz.mostrar ? 0 : -width
            opacity: raiz.mostrar ? 1 : 0
            // Al abrir los avisos se va rápido, por delante de las ventanas que se apartan (260 ms en tinta-maximizar).
            Behavior on x { NumberAnimation { duration: raiz.avisos ? 180 : 320; easing.type: Easing.OutCubic } }
            Behavior on opacity { NumberAnimation { duration: raiz.avisos ? 140 : 260 } }

            ListView {
                id: lista
                x: raiz.margen; width: parent.width - raiz.margen
                height: Math.min(contentHeight + 2 * raiz.relleno, parent.height)
                y: Math.round((parent.height - height) / 2)
                topMargin: raiz.relleno; bottomMargin: raiz.relleno
                spacing: raiz.separacion
                model: modelo
                delegate: Tarjeta {}
                cacheBuffer: 100000            // no recrear miniaturas al desplazarse
                boundsBehavior: Flickable.StopAtBounds
                flickDeceleration: 2500
                displaced: Transition { NumberAnimation { properties: "y"; duration: 260; easing.type: Easing.OutCubic } }
                Behavior on contentY { enabled: !lista.moving; NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
            }
            // Indicador discreto de que hay más tarjetas por encima o por debajo
            Rectangle {
                visible: lista.contentHeight > lista.height - 2 * raiz.relleno
                x: 4; width: 3; radius: 1.5; color: raiz.texto; opacity: 0.35
                y: lista.y + lista.visibleArea.yPosition * lista.height
                height: Math.max(24, lista.visibleArea.heightRatio * lista.height)
            }
        }
    }
    }

    component Tarjeta: Item {
        id: tarjeta
        required property string uid
        readonly property var ventana: raiz.mapa[uid] || null
        readonly property real proporcion: raiz.proporcionDe(ventana)
        readonly property bool encima: zona.containsMouse

        readonly property var medida: raiz.medidas(proporcion)
        width: medida.w
        height: medida.h

        // Entrada: el efecto tinta-minimizar trae la ventana hasta este hueco (≈480 ms); la tarjeta aparece
        // plana justo cuando llega, y luego se inclina.
        opacity: 0
        property bool asentada: false
        Component.onCompleted: {
            if (Date.now() - (raiz.recien[uid] || 0) < 1500) entrada.start()
            else { opacity = 1; asentada = true }   // ya estaba (p. ej. al cargar el script)
        }
        SequentialAnimation {
            id: entrada
            PauseAnimation { duration: 340 }
            NumberAnimation { target: tarjeta; property: "opacity"; from: 0; to: 1; duration: 140 }
            ScriptAction { script: tarjeta.asentada = true }
        }

        transform: [
            // Perspectiva de verdad (Rotation en QML es ortográfica y solo estrecharía la tarjeta):
            // el lado izquierdo queda cerca y el derecho se aleja, girada hacia el centro de la pantalla.
            Matrix4x4 {
                readonly property real k: tarjeta.inclina
                readonly property real c: tarjeta.height / 2
                matrix: Qt.matrix4x4(1, 0, 0, 0,
                                     c * k, 1, 0, 0,
                                     0, 0, 1, 0,
                                     k, 0, 0, 1)
            }
        ]
        property real inclina: encima || !asentada ? 0 : 0.43 / width   // misma inclinación sea cual sea el ancho
        Behavior on inclina { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
        scale: zona.pressed ? 0.96 : tarjeta.encima ? 1.07 : 1
        transformOrigin: Item.Left
        Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

        Kirigami.ShadowedRectangle {
            anchors.fill: parent
            radius: 10
            color: "#141216"
            shadow { size: tarjeta.encima ? 22 : 14; color: Qt.rgba(0, 0, 0, 0.55); yOffset: 4 }
            border { width: 1; color: tarjeta.encima ? Qt.rgba(226/255, 88/255, 44/255, 0.85) : Qt.rgba(1, 1, 1, 0.16) }
        }

        Item {
            id: imagen
            anchors.fill: parent; anchors.margins: 1
            layer.enabled: true
            layer.effect: MultiEffect {
                maskEnabled: true; maskSource: mascara
                maskThresholdMin: 0.5; maskSpreadAtMin: 1.0
            }
            WindowThumbnail {
                anchors.fill: parent
                client: tarjeta.ventana
            }
        }
        Rectangle {
            id: mascara
            anchors.fill: imagen; radius: 9
            layer.enabled: true; layer.smooth: true
            visible: false
        }

        Kirigami.Icon {
            width: 30; height: 30
            x: -6; y: parent.height - height + 6
            source: tarjeta.ventana ? tarjeta.ventana.icon : "window"
        }

        Text {
            anchors { top: parent.bottom; topMargin: 4; left: parent.left; right: parent.right }
            text: tarjeta.ventana ? tarjeta.ventana.caption : ""
            color: raiz.texto; font.family: "Inter"; font.pixelSize: 11
            elide: Text.ElideRight; horizontalAlignment: Text.AlignHCenter
            style: Text.Outline; styleColor: Qt.rgba(0, 0, 0, 0.5)
            opacity: tarjeta.encima ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 160 } }
        }

        MouseArea {
            id: zona
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton
            cursorShape: Qt.PointingHandCursor
            onClicked: function (ev) {
                var w = tarjeta.ventana
                if (!w) return
                if (ev.button === Qt.MiddleButton) { w.closeWindow(); return }
                w.minimized = false
                raiz.gesto = false
                Workspace.activeWindow = w
            }
        }
    }
}

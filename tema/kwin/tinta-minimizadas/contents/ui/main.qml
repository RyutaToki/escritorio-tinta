// Tinta · Minimizadas a la izquierda
// Como el Organizador visual de macOS: cada ventana que minimizas aparece como una miniatura en vivo,
// ligeramente girada, en una columna en el borde izquierdo. Clic = vuelve al frente; clic central = cerrar.
// Flota siempre por encima de las ventanas; solo se aparta ante algo a pantalla completa (un vídeo, un juego),
// y entonces tocar el borde izquierdo con el ratón la hace asomar.
import QtQuick
import QtQuick.Window as QW
import QtQuick.Effects
import org.kde.kirigami as Kirigami
import org.kde.kwin

Item {
    id: raiz

    // ── Medidas y paleta (las de Tinta: tema/../plasmoides/_comun/Tema.js) ──
    // Todas las tarjetas ocupan más o menos la misma superficie, con la forma de su ventana
    // (las apaisadas, más anchas y bajas; las altas, más estrechas). Copiado en tinta-minimizar.
    readonly property int superficie: 36000          // px² (≈ 240×150)
    readonly property int anchoMin: 150
    readonly property int anchoMax: 270
    readonly property int altoMin: 100
    readonly property int altoMax: 180
    function medidas(p) {   // p = alto / ancho de la ventana
        var w = Math.sqrt(superficie / p), h = Math.sqrt(superficie * p)
        w = Math.max(anchoMin, Math.min(anchoMax, w)); h = Math.max(altoMin, Math.min(altoMax, h))
        return { w: Math.round(w), h: Math.round(h) }
    }
    readonly property int separacion: 24
    readonly property int margen: 14          // distancia al borde de la pantalla
    readonly property int maxTarjetas: 5
    readonly property color texto: "#f3efe9"
    readonly property color acento: "#e2582c"

    // ── Estado ──
    property var mapa: ({})        // internalId → ventana
    property var cuando: ({})      // internalId → momento en que se minimizó (más reciente arriba)
    property bool ocupado: false   // hay una ventana a pantalla completa en este escritorio
    property bool asomado: false   // el ratón ha tocado el borde izquierdo
    readonly property bool mostrar: modelo.count > 0 && (!ocupado || asomado)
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
        mapa = m
        for (var j = modelo.count - 1; j >= 0; j--)
            if (nuevas.indexOf(modelo.get(j).uid) < 0) modelo.remove(j)
        for (var k = 0; k < nuevas.length; k++) {
            var donde = -1
            for (var n = 0; n < modelo.count; n++) if (modelo.get(n).uid === nuevas[k]) { donde = n; break }
            if (donde < 0) modelo.insert(k, { uid: nuevas[k] })
            else if (donde !== k) modelo.move(donde, k, 1)
        }
        tapado.restart()
    }

    // ¿Hay algo a pantalla completa? Entonces la franja se aparta (con ventanas normales o maximizadas, flota encima).
    function calcularTapado() {
        var pila = Workspace.windows, t = false
        for (var i = 0; i < pila.length && !t; i++) {
            var w = pila[i]
            if (candidata(w) && w.fullScreen && !w.minimized && enEsteEscritorio(w)) t = true
        }
        ocupado = t
    }
    Timer { id: tapado; interval: 60; onTriggered: raiz.calcularTapado() }
    Timer { id: retirar; interval: 450; onTriggered: raiz.asomado = false }

    // KWin gestiona la franja como una ventana más: siempre encima y fuera del dock, Alt+Tab y paginador.
    function fijarFranja(w) {
        if (!w || w.caption !== franja.title) return false
        w.keepAbove = true; w.skipTaskbar = true; w.skipSwitcher = true; w.skipPager = true
        return true
    }
    function vigilar(w) {
        if (fijarFranja(w)) return
        if (!candidata(w)) return
        w.minimizedChanged.connect(function () {
            if (w.minimized) raiz.cuando[w.internalId.toString()] = Date.now()
            raiz.refrescar()
        })
        w.fullScreenChanged.connect(function () { tapado.restart() })
        w.desktopsChanged.connect(raiz.refrescar)
    }

    Connections {
        target: Workspace
        function onWindowAdded(w) { raiz.vigilar(w); Qt.callLater(raiz.refrescar) }
        function onWindowRemoved(w) { Qt.callLater(raiz.refrescar) }
        function onCurrentDesktopChanged() { raiz.refrescar() }
        function onCurrentActivityChanged() { raiz.refrescar() }
        function onWindowActivated() { tapado.restart() }
        function onScreensChanged() { raiz.refrescar() }
        function onCursorPosChanged() {
            var p = Workspace.cursorPos
            if (p.x <= raiz.area.x + 1 && p.y >= franja.y && p.y <= franja.y + franja.height) {
                retirar.stop(); raiz.asomado = true
            } else if (raiz.asomado) {
                if (p.x > raiz.area.x + franja.width + 24) { if (!retirar.running) retirar.start() }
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
    QW.Window {   // «Window» a secas es la clase de ventana de KWin
        id: franja
        title: "tinta-minimizadas"
        flags: Qt.BypassWindowManagerHint | Qt.FramelessWindowHint | Qt.WindowDoesNotAcceptFocus | Qt.WindowStaysOnTopHint
        color: "transparent"
        transientParent: null    // sin esto Qt espera a que «se muestre» el Item raíz, que nunca es visible
        width: raiz.anchoMax + raiz.margen + 40
        height: Math.max(1, Math.min(columna.implicitHeight + 40, raiz.area.height))
        x: raiz.area.x
        y: raiz.area.y + Math.round((raiz.area.height - height) / 2)
        // Se mantiene visible mientras dura la animación de salida.
        visible: raiz.mostrar || contenido.x > -contenido.width + 1
        onHeightChanged: tapado.restart()

        Item {
            id: contenido
            width: franja.width; height: franja.height
            x: raiz.mostrar ? 0 : -width
            opacity: raiz.mostrar ? 1 : 0
            Behavior on x { NumberAnimation { duration: 320; easing.type: Easing.OutCubic } }
            Behavior on opacity { NumberAnimation { duration: 260 } }

            Column {
                id: columna
                x: raiz.margen; anchors.verticalCenter: parent.verticalCenter
                spacing: raiz.separacion

                move: Transition { NumberAnimation { properties: "y"; duration: 260; easing.type: Easing.OutCubic } }

                Repeater {
                    model: modelo
                    delegate: Tarjeta {}
                }
            }
        }
    }

    component Tarjeta: Item {
        id: tarjeta
        required property string uid
        readonly property var ventana: raiz.mapa[uid] || null
        readonly property real proporcion: ventana && ventana.frameGeometry.width > 0
            ? ventana.frameGeometry.height / ventana.frameGeometry.width : 0.62
        readonly property bool encima: zona.containsMouse

        readonly property var medida: raiz.medidas(proporcion)
        width: medida.w
        height: medida.h

        // Entrada: el efecto tinta-minimizar trae la ventana hasta este hueco (≈480 ms); la tarjeta aparece
        // plana justo cuando llega, y luego se inclina.
        opacity: 0
        property bool asentada: false
        Component.onCompleted: entrada.start()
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
                Workspace.activeWindow = w
            }
        }
    }
}

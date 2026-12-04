// Isla dinámica de Tinta. Vive en un panel superior transparente; cambia de tamaño con un muelle según el estado.
// Al pulsarla gotea hacia abajo como tinta y se despliega en un chat horizontal con Claude (con su muñequito).
// Lee el estado de Claude de ~/.local/state/escritorio-tinta/claude.json (lo escribe `tinta-claude`).
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5
import org.kde.plasma.private.mpris as Mpris
import "comun"
import "comun/Tema.js" as T

PlasmoidItem {
    id: root
    switchWidth: 100000; switchHeight: 100000
    preferredRepresentation: compactRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    toolTipMainText: ""; toolTipSubText: ""

    property var claude: ({ estado: "reposo", chat: [] })
    property real ultimaT: 0
    readonly property bool pensando: claude.estado === "pensando"
    readonly property bool lista: claude.estado === "lista"
    readonly property var chat: claude.chat || []
    Mpris.Mpris2Model { id: mpris }
    readonly property var jugador: mpris.currentPlayer
    readonly property bool sonando: !!jugador && jugador.playbackStatus === Mpris.PlaybackStatus.Playing
    readonly property string modo: pensando ? "pensando" : lista ? "aviso" : sonando ? "musica" : "reposo"
    readonly property string animo: pensando ? "pensando" : lista ? "contento" : "reposo"
    property string hora: Qt.formatTime(new Date(), "HH:mm")
    Timer { interval: 5000; running: true; repeat: true; onTriggered: root.hora = Qt.formatTime(new Date(), "HH:mm") }

    readonly property string archivo: "/home/ryutatoki/.local/state/escritorio-tinta/claude.json"
    // Al confirmar el apagado, `cierre-al-apagar` escribe "1" aquí (y "0" si se cancela; "2" es la fase de polvo). La ventana de la isla es una
    // ventana flotante de plasmashell que KWin no sabe cerrar: si sigue visible, el apagado se para con
    // "No se han cerrado: Plasma". Por eso se oculta ella sola.
    readonly property string archivoApagado: "/run/user/1000/tinta-apagando"
    property bool apagando: false
    property bool arrancada: false
    onApagandoChanged: {
        if (apagando) ventana.visible = false
        else if (arrancada) { root.colocar(); ventana.visible = true }
    }
    function leerApagado() {
        if (!root.xhrLocal) { ex.connectSource("cat " + root.archivoApagado + " 2>/dev/null"); return }
        var x = new XMLHttpRequest()
        x.onreadystatechange = function () {
            if (x.readyState === XMLHttpRequest.DONE) root.apagando = Number((x.responseText || "").trim()) >= 1
        }
        try { x.open("GET", "file://" + root.archivoApagado); x.send() } catch (e) {}
    }
    P5.DataSource {
        id: ex; engine: "executable"
        onNewData: (src, data) => {
            if (src.indexOf(root.archivoApagado) >= 0) root.apagando = Number((data["stdout"] || "").trim()) >= 1
            else if (src.indexOf("cat ") === 0) root.procesarEstado(data["stdout"] || "{}")
            disconnectSource(src)
        }
    }
    function procesarEstado(txt) {
        try { var d = JSON.parse(txt); if (d.t !== root.ultimaT) { root.ultimaT = d.t || 0; root.claude = d } } catch (e) {}
    }
    // Lee el estado sin lanzar procesos (XMLHttpRequest local, necesita QML_XHR_ALLOW_FILE_READ=1 en Plasma:
    // lo pone ~/.config/environment.d/tinta.conf). Si no está permitido, vuelve a «cat» por el motor executable.
    property bool xhrLocal: true
    function leerEstado() {
        if (!root.xhrLocal) { ex.connectSource("cat " + root.archivo + " 2>/dev/null"); return }
        var x = new XMLHttpRequest()
        x.onreadystatechange = function () {
            if (x.readyState !== XMLHttpRequest.DONE) return
            if (x.responseText) root.procesarEstado(x.responseText)
            else if (x.status !== 200) { root.xhrLocal = false; root.leerEstado() }
        }
        try { x.open("GET", "file://" + root.archivo); x.send() } catch (e) { root.xhrLocal = false; root.leerEstado() }
    }
    function orden(o) { ex.connectSource(o + " # " + Date.now()) }
    function citar(t) { return "'" + t.replace(/'/g, "'\\''") + "'" }
    Timer { interval: root.pensando ? 450 : 900; running: true; repeat: true; triggeredOnStart: true
        onTriggered: { root.leerEstado(); root.leerApagado() } }

    function enviar(t) {
        t = (t || "").trim(); if (!t || root.pensando) return
        // se pinta al momento; el puente confirma enseguida
        var c = JSON.parse(JSON.stringify(root.claude)); c.chat = (c.chat || []).concat([{ de: "tu", texto: t }])
        c.estado = "pensando"; c.actividad = "Leyendo tu pregunta…"; root.claude = c
        root.orden("tinta-claude chat " + citar(t))
    }
    function nueva() { root.orden("tinta-claude nuevo"); root.claude = { estado: "reposo", chat: [] } }
    function vista() {
        if (!root.lista) return
        root.orden("tinta-claude vista")
        var c = JSON.parse(JSON.stringify(root.claude)); c.estado = "reposo"; root.claude = c
    }


    // ======================= Píldora =======================
    compactRepresentation: Item {
        id: hueco
        readonly property size tam: root.modo === "pensando" ? Qt.size(400, 58)
                                  : root.modo === "musica" ? Qt.size(280, 44)
                                  : root.modo === "aviso" ? Qt.size(320, 44) : Qt.size(200, 36)
        // Solo se anima la píldora (dibujo puro). El hueco del panel cambia una sola vez: al crecer en el acto
        // y al encoger cuando acaba la animación. Si siguiera a la píldora, KWin redimensionaría la ventana del
        // panel en cada fotograma, y de ahí venían los tirones.
        property real w: tam.width; property real h: tam.height
        Behavior on w { NumberAnimation { duration: 340; easing.type: Easing.OutBack; easing.overshoot: 0.9 } }
        Behavior on h { NumberAnimation { duration: 300; easing.type: Easing.OutBack; easing.overshoot: 0.9 } }
        property real ancho: tam.width
        onTamChanged: { if (tam.width >= ancho) { encoger.stop(); ancho = tam.width } else encoger.restart() }
        Timer { id: encoger; interval: 360; onTriggered: hueco.ancho = hueco.tam.width }
        Layout.minimumWidth: ancho; Layout.preferredWidth: ancho; Layout.maximumWidth: ancho
        Layout.fillHeight: true

        Rectangle {
            id: pildora
            anchors.horizontalCenter: parent.horizontalCenter; y: 0
            // sin borde: un filo claro sobre una ventana oscura se veía como un contorno gris
            width: hueco.w; height: hueco.h; radius: Math.min(height / 2, 29); color: T.isla
            clip: true; antialiasing: true
            opacity: root.pildoraOculta ? 0 : 1
            scale: root.abierto ? 1 : (zona.pressed || root.pulsada) ? 0.97 : 1
            Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

            Component.onCompleted: { root.pildoraItem = pildora; root.huecoItem = hueco }
            MouseArea { id: zona; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                onClicked: root.alternar() }

            CaraPildora { anchors.fill: parent }
        }
    }

    // ======================= Chat: la propia isla que crece =======================
    // Una ventana de Plasma sin fondo vive SIEMPRE encima de la píldora y con su tamaño exacto (si apareciera al abrir,
    // KWin la animaría como ventana nueva y se vería un recuadro encima de la isla). Cerrada es transparente y es ella
    // la que recibe el clic. Al abrir se agranda (aún transparente), se esconde la píldora del panel y en su lugar,
    // en el mismo píxel, la isla crece a la vez a lo ancho y a lo alto hasta ser el chat, con un rebote.
    fullRepresentation: Item {}
    onExpandedChanged: if (root.expanded) { root.expanded = false; abrir() }   // atajo de teclado del applet (Meta+C)

    readonly property int anchoChat: 780
    readonly property int altoChat: 390
    property bool abierto: false          // abierto a efectos lógicos (desde que empieza a abrir hasta que acaba de cerrar)
    property bool grande: false           // la ventana tiene el tamaño del chat
    property bool gotaVisible: false      // se dibuja la isla de la ventana
    property bool pildoraOculta: false    // la píldora del panel se esconde (mientras la isla de la ventana la sustituye)
    property bool pulsada: false
    property Item pildoraItem: null
    property Item huecoItem: null
    readonly property size tamPildora: huecoItem ? huecoItem.tam : Qt.size(200, 36)
    onTamPildoraChanged: if (!grande) Qt.callLater(colocar)

    function colocar() {
        if (!root.pildoraItem) return
        var t = root.pildoraItem.mapToGlobal(root.pildoraItem.width / 2, 0)
        ventana.x = Math.round(t.x - lienzo.width / 2)
        ventana.y = Math.round(t.y)
    }
    Timer { interval: 1500; running: true; onTriggered: { root.arrancada = true; root.colocar(); ventana.visible = !root.apagando } }
    Timer { interval: 4000; running: !root.grande; repeat: true; onTriggered: root.colocar() }   // por si el panel se mueve

    function abrir() {
        if (root.abierto || !root.pildoraItem) return
        gota.pw = root.tamPildora.width; gota.ph = root.tamPildora.height
        gota.bw = 0; gota.bh = 0; contenido.opacity = 0
        root.abierto = true; root.tocado = false
        root.grande = true; root.colocar()
        cerrando.stop(); abriendo.restart()
    }
    function cerrar() {
        if (!root.abierto || cerrando.running) return
        abriendo.stop(); recoger.stop()
        root.vista()                       // la píldora pasa ya (oculta) a su tamaño final...
        Qt.callLater(function () {         // ...y la isla encoge justo hasta ese tamaño
            gota.pw = root.tamPildora.width; gota.ph = root.tamPildora.height
            cerrando.restart()
        })
    }
    function alternar() { root.abierto ? cerrar() : abrir() }

    // Respuesta nueva: se despliega para enseñarla y, si no la tocas, se recoge a los 8 s.
    property bool tocado: false
    onListaChanged: if (lista && !root.abierto) { abrir(); recoger.restart() }
    onAbiertoChanged: if (!abierto) root.vista()
    Timer { id: recoger; interval: 8000; onTriggered: if (!root.tocado) root.cerrar() }

    SequentialAnimation {
        id: abriendo
        PauseAnimation { duration: 40 }      // que KWin aplique el nuevo tamaño y posición antes de cambiar de píldora
        // La isla de la ventana y la píldora del panel son idénticas en ese instante, pero están en ventanas distintas y
        // KWin puede pintarlas en fotogramas diferentes: se solapan un momento en vez de cambiar de golpe (si no, parpadea).
        ScriptAction { script: root.gotaVisible = true }
        PauseAnimation { duration: 50 }
        ScriptAction { script: root.pildoraOculta = true }
        ParallelAnimation {
            NumberAnimation { target: gota; property: "bw"; to: 1; duration: 520; easing.type: Easing.OutBack; easing.overshoot: 1.15 }
            NumberAnimation { target: gota; property: "bh"; to: 1; duration: 600; easing.type: Easing.OutBack; easing.overshoot: 1.0 }
            SequentialAnimation { PauseAnimation { duration: 230 }
                NumberAnimation { target: contenido; property: "opacity"; to: 1; duration: 220; easing.type: Easing.OutCubic } }
        }
        ScriptAction { script: { ventana.requestActivate(); if (!root.lista) campo.forceActiveFocus() } }
    }
    SequentialAnimation {
        id: cerrando
        NumberAnimation { target: contenido; property: "opacity"; to: 0; duration: 100 }
        ParallelAnimation {
            NumberAnimation { target: gota; property: "bw"; to: 0; duration: 380; easing.type: Easing.InOutCubic }
            NumberAnimation { target: gota; property: "bh"; to: 0; duration: 330; easing.type: Easing.InOutCubic }
        }
        // La píldora del panel reaparece debajo (idéntica) y la isla de la ventana se funde encima: aunque KWin pinte
        // las dos ventanas en fotogramas distintos, nunca hay un instante sin ninguna de las dos (antes, parpadeo).
        ScriptAction { script: root.pildoraOculta = false }
        PauseAnimation { duration: 70 }
        NumberAnimation { target: gota; property: "opacity"; to: 0; duration: 140; easing.type: Easing.InOutQuad }
        ScriptAction { script: { root.gotaVisible = false; gota.opacity = 1 } }
        PauseAnimation { duration: 90 }    // la ventana se encoge cuando ya no se dibuja nada en ella
        ScriptAction { script: { root.abierto = false; root.grande = false; root.colocar() } }
    }

    PlasmaCore.Dialog {
        id: ventana
        visible: false
        location: PlasmaCore.Types.Floating
        type: PlasmaCore.Dialog.Normal
        backgroundHints: PlasmaCore.Dialog.NoBackground
        color: "transparent"
        flags: Qt.WindowStaysOnTopHint | Qt.FramelessWindowHint
        hideOnWindowDeactivate: false
        onActiveChanged: if (!active && root.abierto && !abriendo.running) root.cerrar()

        mainItem: Item {
            id: lienzo
            width: root.grande ? root.anchoChat + 40 : Math.round(root.tamPildora.width)
            height: root.grande ? root.altoChat + 60 : Math.round(root.tamPildora.height)
            Keys.onEscapePressed: root.cerrar()

            // Cerrada: esta ventana transparente tapa la píldora, así que el clic se recoge aquí.
            MouseArea {
                anchors.fill: parent; enabled: !root.abierto; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                onPressed: root.pulsada = true; onReleased: root.pulsada = false; onCanceled: root.pulsada = false
                onClicked: (m) => { if (root.modo === "musica" && m.x < 44) { if (root.jugador) root.jugador.PlayPause() } else root.abrir() }
            }

            // ---- La isla creciendo ----
            Item {
                id: gota
                visible: root.gotaVisible
                property real pw: 200; property real ph: 36      // píldora de partida
                property real bw: 0; property real bh: 0         // 0→1: a lo ancho y a lo alto (a la vez)
                width: Math.max(10, pw + (root.anchoChat - pw) * bw)
                height: Math.max(10, ph + (root.altoChat - ph) * bh)
                x: Math.round((lienzo.width - width) / 2); y: 0

                Rectangle {
                    anchors.fill: parent
                    color: T.isla; antialiasing: true
                    radius: Math.min(height / 2, Math.min(gota.ph / 2, 29) * (1 - gota.bh) + 30 * gota.bh)
                }
                // brillo de tinta mojada en el borde inferior
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 1
                    width: parent.width * 0.5; height: 1; opacity: 0.5 * Math.min(1, gota.bh)
                    gradient: Gradient { orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: "transparent" } GradientStop { position: 0.5; color: Qt.rgba(1, 1, 1, 0.22) } GradientStop { position: 1; color: "transparent" } }
                }
                // lo que mostraba la píldora sigue en su sitio y se funde mientras crece (o aparece al final al encoger)
                CaraPildora {
                    width: gota.pw; height: gota.ph; anchors.horizontalCenter: parent.horizontalCenter; y: 0
                    opacity: Math.max(0, 1 - Math.max(gota.bw, gota.bh) * 4)
                }
            }

            // ---- Contenido (horizontal) ----
            Item {
                id: contenido
                x: 20; y: 0; width: root.anchoChat; height: root.altoChat
                opacity: 0; visible: opacity > 0
                HoverHandler { onHoveredChanged: if (hovered) root.tocado = true }

                RowLayout {
                    anchors.fill: parent; anchors.margins: 22; anchors.topMargin: 20; spacing: 20

                    // Columna izquierda: el muñequito y atajos
                    ColumnLayout {
                        Layout.preferredWidth: 190; Layout.maximumWidth: 190; Layout.fillHeight: true; spacing: 10
                        Rectangle {
                            Layout.preferredWidth: 96; Layout.preferredHeight: 96; radius: 28
                            color: Qt.rgba(1, 1, 1, 0.05); border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.08)
                            Clawd { id: grande; anchors.centerIn: parent; anchors.verticalCenterOffset: -2; lado: 62; animo: root.animo
                                Timer { interval: 5200; running: root.abierto && root.animo === "reposo"; repeat: true
                                    onTriggered: { grande.animo = "contento"; grande.animo = Qt.binding(function () { return root.animo }) } } }
                        }
                        Text { text: "Claude"; color: T.texto; font.family: T.fuente; font.pixelSize: 19; font.weight: Font.DemiBold }
                        Row { spacing: 6
                            Rectangle { width: 7; height: 7; radius: 3.5; anchors.verticalCenter: parent.verticalCenter
                                color: root.pensando ? T.acento : T.ok
                                SequentialAnimation on opacity { running: root.pensando && root.abierto; loops: Animation.Infinite
                                    NumberAnimation { to: 0.3; duration: 500 } NumberAnimation { to: 1; duration: 500 } } }
                            Text { width: 170; elide: Text.ElideRight; color: T.suave; font.family: T.fuente; font.pixelSize: 12
                                text: root.pensando ? (root.claude.actividad || "Pensando…") : "Listo para ayudarte" } }
                        Item { Layout.fillHeight: true }
                        Repeater { model: ["¿Qué tengo esta semana?", "¿Por qué va lento el PC?", "Ordena mis Descargas"]
                            Chip { texto: modelData; onPulsado: root.enviar(modelData) } }
                        Chip { texto: "↺  Conversación nueva"; tenue: true; onPulsado: root.nueva() }
                    }

                    Rectangle { Layout.fillHeight: true; Layout.preferredWidth: 1; color: Qt.rgba(1, 1, 1, 0.08) }

                    // Columna derecha: conversación y caja de texto
                    ColumnLayout {
                        Layout.fillWidth: true; Layout.fillHeight: true; spacing: 12
                        Item {
                            Layout.fillWidth: true; Layout.fillHeight: true
                            Column {
                                anchors.centerIn: parent; spacing: 6; visible: root.chat.length === 0 && !root.pensando
                                Text { anchors.horizontalCenter: parent.horizontalCenter; text: "¿En qué te ayudo?"; color: T.texto
                                    font.family: T.fuente; font.pixelSize: 20; font.weight: Font.DemiBold }
                                Text { anchors.horizontalCenter: parent.horizontalCenter; color: T.suave; font.family: T.fuente; font.pixelSize: 12
                                    text: "Tu semana, el rendimiento del PC, archivos… pregunta lo que quieras." }
                            }
                            ListView {
                                id: lista
                                anchors.fill: parent; clip: true; spacing: 10
                                model: root.chat
                                boundsBehavior: Flickable.StopAtBounds
                                onCountChanged: Qt.callLater(positionViewAtEnd)
                                Connections { target: root; function onAbiertoChanged() { if (root.abierto) Qt.callLater(lista.positionViewAtEnd) } }
                                QQC.ScrollBar.vertical: QQC.ScrollBar { policy: QQC.ScrollBar.AsNeeded }
                                delegate: Item {
                                    id: fila
                                    required property var modelData
                                    readonly property bool mio: modelData.de === "tu"
                                    width: lista.width; height: burbuja.height
                                    Rectangle {
                                        id: burbuja
                                        readonly property real maxW: lista.width * 0.8
                                        x: fila.mio ? fila.width - width - 10 : 0
                                        width: Math.min(maxW, medida.advanceWidth + 30); height: txt.contentHeight + 20
                                        radius: 16
                                        color: fila.mio ? T.acento : Qt.rgba(1, 1, 1, 0.07)
                                        border.width: fila.mio ? 0 : 1; border.color: Qt.rgba(1, 1, 1, 0.09)
                                        opacity: 0; property real dy: 10; transform: Translate { y: burbuja.dy }
                                        Component.onCompleted: entrada.start()
                                        ParallelAnimation { id: entrada
                                            NumberAnimation { target: burbuja; property: "opacity"; to: 1; duration: 220; easing.type: Easing.OutCubic }
                                            NumberAnimation { target: burbuja; property: "dy"; to: 0; duration: 320; easing.type: Easing.OutBack } }
                                        TextMetrics { id: medida; font: txt.font; text: fila.modelData.texto || "" }
                                        TextEdit {
                                            id: txt; x: 14; y: 10; width: burbuja.width - 28
                                            text: fila.modelData.texto || ""; wrapMode: Text.Wrap; readOnly: true; selectByMouse: true
                                            textFormat: fila.mio ? TextEdit.PlainText : TextEdit.MarkdownText
                                            color: fila.mio ? "#ffffff" : T.texto; selectionColor: fila.mio ? "#ffffff" : T.acento
                                            selectedTextColor: fila.mio ? T.acento : "#ffffff"
                                            font.family: T.fuente; font.pixelSize: 13
                                            onLinkActivated: (l) => Qt.openUrlExternally(l)
                                        }
                                    }
                                }
                                footer: Item {
                                    width: lista.width; height: root.pensando ? 52 : 0; visible: root.pensando
                                    Rectangle { y: 10; width: 70; height: 36; radius: 16; color: Qt.rgba(1, 1, 1, 0.07); border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.09)
                                        Puntos { anchors.centerIn: parent } }
                                    onHeightChanged: Qt.callLater(lista.positionViewAtEnd)
                                }
                            }
                        }
                        RowLayout {
                            Layout.fillWidth: true; spacing: 8
                            QQC.TextField {
                                id: campo
                                Layout.fillWidth: true; implicitHeight: 42; leftPadding: 18; rightPadding: 14
                                placeholderText: root.pensando ? "Claude está respondiendo…" : "Escríbele a Claude…"
                                placeholderTextColor: T.tenue; color: T.texto; font.family: T.fuente; font.pixelSize: 13
                                selectByMouse: true; selectionColor: T.acento
                                background: Rectangle { radius: 21; color: Qt.rgba(1, 1, 1, 0.06); border.width: 1
                                    border.color: campo.activeFocus ? T.acento : Qt.rgba(1, 1, 1, 0.12)
                                    Behavior on border.color { ColorAnimation { duration: 160 } } }
                                onTextChanged: root.tocado = true
                                Keys.onReturnPressed: { root.enviar(text); text = "" }
                                Keys.onEnterPressed: { root.enviar(text); text = "" }
                                Keys.onEscapePressed: root.cerrar()
                            }
                            Rectangle {
                                width: 42; height: 42; radius: 21
                                readonly property bool activo: campo.text.trim().length > 0 && !root.pensando
                                color: activo ? (mm.containsMouse ? T.acentoClaro : T.acento) : Qt.rgba(1, 1, 1, 0.08)
                                Behavior on color { ColorAnimation { duration: 160 } }
                                scale: mm.pressed ? 0.9 : 1; Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutBack } }
                                Text { anchors.centerIn: parent; text: "↑"; color: "#fff"; font.family: T.fuente; font.pixelSize: 18; font.weight: Font.DemiBold }
                                MouseArea { id: mm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: { root.enviar(campo.text); campo.text = "" } }
                            }
                            Boton { icono: "✕"; pista: "Cerrar"; onPulsado: root.cerrar() }
                        }
                    }
                }
            }
        }
    }

    // Lo que enseña la píldora (reposo, aviso, pensando, música). Lo usan la píldora del panel y la isla de la
    // ventana: así, cuando una sustituye a la otra, se ven exactamente igual y no hay salto.
    component CaraPildora: Item {
        // ---- Reposo / aviso compacto ----
        Item {
            anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 16
            opacity: root.modo === "reposo" || root.modo === "aviso" ? 1 : 0; visible: opacity > 0
            scale: 0.92 + 0.08 * opacity
            Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
            Row { anchors.verticalCenter: parent.verticalCenter; spacing: 9
                Clawd { lado: 20; animo: root.animo; anchors.verticalCenter: parent.verticalCenter; anchors.verticalCenterOffset: -2 }
                Text { text: root.lista ? "Respuesta lista" : "Claude"; color: T.texto; font.family: T.fuente; font.pixelSize: 13; font.weight: Font.DemiBold
                    anchors.verticalCenter: parent.verticalCenter } }
            Text { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: root.hora
                color: T.suave; font.family: T.fuente; font.pixelSize: 13; font.features: { "tnum": 1 } }
        }
    
        // ---- Pensando ----
        Item {
            anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 18
            opacity: root.modo === "pensando" ? 1 : 0; visible: opacity > 0
            scale: 0.92 + 0.08 * opacity
            Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
            Clawd { id: andando; lado: 30; animo: "pensando"; anchors.verticalCenter: parent.verticalCenter; anchors.verticalCenterOffset: -3 }
            Column { anchors.left: andando.right; anchors.leftMargin: 12; anchors.right: puntos.left; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter; spacing: 2
                Text { text: "Claude está pensando"; color: T.texto; font.family: T.fuente; font.pixelSize: 13; font.weight: Font.DemiBold }
                Text { width: parent.width; text: root.claude.actividad || ""; color: T.suave; font.family: T.fuente; font.pixelSize: 11; elide: Text.ElideRight } }
            Puntos { id: puntos; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter }
        }
    
        // ---- Música (la carátula pausa/reanuda; el resto abre el chat) ----
        Item {
            anchors.fill: parent; anchors.leftMargin: 7; anchors.rightMargin: 16
            opacity: root.modo === "musica" ? 1 : 0; visible: opacity > 0
            scale: 0.92 + 0.08 * opacity
            Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
            Rectangle { id: cara; width: 30; height: 30; radius: 15; anchors.verticalCenter: parent.verticalCenter; color: "#222"; clip: true
                Image { anchors.fill: parent; source: root.jugador ? root.jugador.artUrl : ""; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(60, 60) }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (root.jugador) root.jugador.PlayPause() } }
            Text { anchors.left: cara.right; anchors.leftMargin: 10; anchors.right: eq.left; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter
                text: root.jugador ? root.jugador.track : ""; color: T.texto; font.family: T.fuente; font.pixelSize: 12; font.weight: Font.Medium; elide: Text.ElideRight }
            Row { id: eq; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; spacing: 3; height: 16
                Repeater { model: 4
                    Rectangle { width: 3; radius: 1.5; color: T.acento; anchors.bottom: parent.bottom; height: 4
                        SequentialAnimation on height { loops: Animation.Infinite; running: root.sonando && visible
                            NumberAnimation { to: 16; duration: 260 + index * 70; easing.type: Easing.InOutSine } NumberAnimation { to: 4 + index * 2; duration: 300 + index * 50; easing.type: Easing.InOutSine } } } } }
        }
    }

    component Chip: Rectangle {
        id: ch; property string texto; property bool tenue: false; signal pulsado
        Layout.fillWidth: true; implicitHeight: 30; radius: 15
        color: mc.containsMouse ? Qt.rgba(1, 1, 1, 0.13) : Qt.rgba(1, 1, 1, ch.tenue ? 0.03 : 0.06)
        border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.09)
        Behavior on color { ColorAnimation { duration: 140 } }
        scale: mc.pressed ? 0.96 : 1; Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutBack } }
        Text { anchors.verticalCenter: parent.verticalCenter; x: 12; width: parent.width - 24; elide: Text.ElideRight; text: ch.texto
            color: ch.tenue ? T.suave : T.texto; font.family: T.fuente; font.pixelSize: 12 }
        MouseArea { id: mc; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ch.pulsado() }
    }

    component Puntos: Row {
        spacing: 4
        Repeater { model: 3
            Rectangle { width: 6; height: 6; radius: 3; color: T.acentoClaro; opacity: 0.25
                SequentialAnimation on opacity { loops: Animation.Infinite; running: root.pensando && visible
                    PauseAnimation { duration: index * 160 } NumberAnimation { to: 1; duration: 260 } NumberAnimation { to: 0.25; duration: 480 } PauseAnimation { duration: (2 - index) * 160 } } } }
    }
    component Boton: Rectangle {
        id: b; property string icono; property string pista; signal pulsado
        Layout.preferredWidth: 34; Layout.preferredHeight: 34; width: 34; height: 34; radius: 17
        color: m.containsMouse ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(1, 1, 1, 0.06)
        Behavior on color { ColorAnimation { duration: 140 } }
        scale: m.pressed ? 0.9 : 1; Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutBack } }
        Text { anchors.centerIn: parent; text: b.icono; color: T.texto; font.family: T.fuente; font.pixelSize: 14 }
        MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: b.pulsado() }
        QQC.ToolTip.visible: m.containsMouse; QQC.ToolTip.text: b.pista; QQC.ToolTip.delay: 600
    }

    // Al apagar, cuando ya se han cerrado las ventanas, el widget se deshace en polvo (ver comun/Polvo.qml).
    Polvo { objetivo: root.compactRepresentationItem; retraso: 0 }
}

// Columna derecha de Tinta: reloj y tiempo, calendario con notas, música y caja de Claude.
// Todo en un único widget para que las tarjetas se animen juntas al abrir/cerrar el mes.
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC
import QtQuick.Effects
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5
import org.kde.plasma.private.mpris as Mpris
import "comun"
import "comun/Tema.js" as T

PlasmoidItem {
    id: root
    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    // ================= Utilidades de fecha =================
    readonly property var diasLargos: ["Domingo", "Lunes", "Martes", "Miércoles", "Jueves", "Viernes", "Sábado"]
    readonly property var letras: ["L", "M", "X", "J", "V", "S", "D"]
    readonly property var meses: ["enero", "febrero", "marzo", "abril", "mayo", "junio", "julio", "agosto", "septiembre", "octubre", "noviembre", "diciembre"]
    function clave(d) { return d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2) + "-" + ("0" + d.getDate()).slice(-2) }
    function deClave(k) { var p = k.split("-"); return new Date(Number(p[0]), Number(p[1]) - 1, Number(p[2])) }
    function lunesDe(d) { var r = new Date(d.getFullYear(), d.getMonth(), d.getDate()); r.setDate(r.getDate() - ((r.getDay() + 6) % 7)); return r }
    function masDias(d, n) { var r = new Date(d.getFullYear(), d.getMonth(), d.getDate()); r.setDate(r.getDate() + n); return r }
    function corto(d) { return d.getDate() + " " + meses[d.getMonth()].slice(0, 3) }

    property date ahora: new Date()
    Timer { interval: 1000; running: true; repeat: true; onTriggered: root.ahora = new Date() }
    readonly property string hoy: clave(ahora)

    // ================= Tiempo (Open-Meteo, gratis y sin clave) =================
    property string tiempo: ""
    function textoTiempo(c) {
        if (c === 0) return "despejado"; if (c <= 2) return "poco nuboso"; if (c === 3) return "nublado"
        if (c <= 48) return "niebla"; if (c <= 57) return "llovizna"; if (c <= 67) return "lluvia"; if (c <= 77) return "nieve"
        if (c <= 82) return "chubascos"; if (c <= 86) return "nieve"; return "tormenta"
    }
    function pedirTiempo() {
        // Sin coordenadas (las pones en la configuración del widget) no se muestra el tiempo
        if (!Plasmoid.configuration.latitud && !Plasmoid.configuration.longitud) { root.tiempo = ""; return }
        var x = new XMLHttpRequest()
        x.onreadystatechange = function () {
            if (x.readyState !== XMLHttpRequest.DONE || x.status !== 200) return
            try { var c = JSON.parse(x.responseText).current; root.tiempo = Math.round(c.temperature_2m) + "° " + root.textoTiempo(c.weather_code) } catch (e) {}
        }
        x.open("GET", "https://api.open-meteo.com/v1/forecast?latitude=" + Plasmoid.configuration.latitud + "&longitude=" + Plasmoid.configuration.longitud
               + "&current=temperature_2m,weather_code&timezone=auto")
        x.send()
    }
    Timer { interval: 30 * 60 * 1000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.pedirTiempo() }
    Connections { target: Plasmoid.configuration; function onLatitudChanged() { root.pedirTiempo() } function onLongitudChanged() { root.pedirTiempo() } }

    // ================= Notas =================
    property var notas: ({})
    P5.DataSource {
        id: ex; engine: "executable"
        onNewData: (src, data) => {
            var out = data["stdout"] || ""
            if (src === "tinta-notas") { try { root.notas = JSON.parse(out) } catch (e) {} }
            else if (src.indexOf("cat ") === 0) root.procesarEstado(out)
            disconnectSource(src)
        }
    }
    function orden(o) { ex.connectSource(o + " # " + Date.now() + Math.random()) }
    Component.onCompleted: ex.connectSource("tinta-notas")
    function guardarNotas(n) {
        root.notas = n
        var s = encodeURIComponent(JSON.stringify(n)).replace(/'/g, "%27")
        orden("tinta-notas guardar '" + s + "'")
    }
    function anadirNota(k, t) { t = t.trim(); if (!t) return; var n = JSON.parse(JSON.stringify(notas)); (n[k] = n[k] || []).push(t); guardarNotas(n) }
    function borrarNota(k, i) { var n = JSON.parse(JSON.stringify(notas)); if (!n[k]) return; n[k].splice(i, 1); if (!n[k].length) delete n[k]; guardarNotas(n) }
    readonly property string proximo: {
        var ks = Object.keys(notas).filter(function (k) { return k >= root.hoy && notas[k].length }).sort()
        if (!ks.length) return "Sin notas pendientes"
        return "Próximo: " + corto(deClave(ks[0])) + " · " + notas[ks[0]][0]
    }

    // ================= Estado del calendario =================
    property bool mes: false
    property int semana: 0               // 0 = esta semana
    property int mesAnio: ahora.getFullYear()
    property int mesNum: ahora.getMonth()
    property string elegido: hoy
    readonly property date lunes: masDias(lunesDe(ahora), semana * 7)
    readonly property string tituloSemana: semana === 0 ? "Esta semana" : semana === 1 ? "Semana que viene" : semana === -1 ? "Semana pasada"
                                          : semana > 0 ? "Dentro de " + semana + " semanas" : "Hace " + (-semana) + " semanas"
    function abrirMes(k) {
        if (k) elegido = k
        var d = deClave(elegido); mesAnio = d.getFullYear(); mesNum = d.getMonth(); mes = true
    }
    function cerrarMes() { semana = Math.round((lunesDe(deClave(elegido)) - lunesDe(ahora)) / 604800000); mes = false }

    // ================= Claude =================
    property real ultimoEnfoque: -1
    property var campoClaude: null
    function enfocarClaude() {
        orden("qdbus6 org.kde.KWin /KWin org.kde.KWin.showDesktop true")
        if (campoClaude) { campoClaude.forceActiveFocus(); campoClaude.selectAll() }
    }
    Connections { target: Plasmoid; function onActivated() { root.enfocarClaude() } }
    readonly property string archivo: "/home/ryutatoki/.local/state/escritorio-tinta/claude.json"
    function procesarEstado(out) {
        try { var d = JSON.parse(out); if (d.enfocar && d.enfocar !== root.ultimoEnfoque) { var primera = root.ultimoEnfoque === -1; root.ultimoEnfoque = d.enfocar; if (!primera) root.enfocarClaude() }
              else if (root.ultimoEnfoque === -1) root.ultimoEnfoque = d.enfocar || 0 } catch (e2) {}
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
    Timer { interval: 900; running: true; repeat: true; triggeredOnStart: true
        onTriggered: root.leerEstado() }
    function preguntar(t) {
        t = t.trim(); if (!t) return
        orden("tinta-claude preguntar '" + t.replace(/'/g, "'\\''") + "'")
    }
    readonly property var sugerencias: [
        { t: "Resume mi semana", p: "Resume mi semana a partir de las notas de mi calendario." },
        { t: "Ordena Descargas", p: "Mira mi carpeta ~/Descargas y propón cómo ordenarla en subcarpetas. No muevas nada todavía: dime el plan." },
        { t: "¿Por qué va lento el PC?", p: "¿Por qué va lento el PC? Mira el rendimiento y dime qué lo frena y qué puedo hacer." },
        { t: "Modo día", p: "Activa el modo día: pon el esquema de color claro BreezeLight con plasma-apply-colorscheme. Dime que para volver basta con pedir «modo noche» (esquema Tinta)." }
    ]

    // ================= Música (MPRIS) =================
    Mpris.Mpris2Model { id: mpris }
    readonly property var jugador: mpris.currentPlayer
    readonly property bool sonando: !!jugador && jugador.playbackStatus === Mpris.PlaybackStatus.Playing
    Timer { interval: 1000; running: root.sonando; repeat: true; onTriggered: if (root.jugador) root.jugador.updatePosition() }

    // =====================================================================
    fullRepresentation: Item {
        id: lienzo
        Layout.minimumWidth: 360; Layout.preferredWidth: 360; Layout.minimumHeight: 860; Layout.preferredHeight: 900
        readonly property real hueco: 16

        // ---------- Reloj ----------
        MultiEffect {   // sombra suave para que el reloj se lea sobre el cielo claro
            source: reloj; anchors.fill: reloj; shadowEnabled: true; shadowColor: Qt.rgba(0, 0, 0, 0.55); shadowBlur: 1.0; shadowScale: 1.02
            shadowVerticalOffset: 2; shadowHorizontalOffset: 0; autoPaddingEnabled: true
        }
        Column {
            id: reloj; anchors.right: parent.right; anchors.rightMargin: 6; y: 0; spacing: 0; visible: false
            Text { anchors.right: parent.right; text: Qt.formatTime(root.ahora, "HH:mm"); color: T.texto
                font.family: T.reloj; font.weight: Font.Light; font.pixelSize: 112; font.letterSpacing: -3; font.features: { "tnum": 1 }
                style: Text.Raised; styleColor: Qt.rgba(0, 0, 0, 0.18) }
            Text { anchors.right: parent.right; anchors.rightMargin: 4
                text: root.diasLargos[root.ahora.getDay()] + " · " + root.ahora.getDate() + " de " + root.meses[root.ahora.getMonth()] + (root.tiempo ? " · " + root.tiempo : "")
                // texto pequeño sobre cielo claro: opaco, algo más grueso y con contorno oscuro suave además de la sombra del reloj
                color: T.texto; font.family: T.fuente; font.pixelSize: 15; font.weight: Font.Medium
                style: Text.Outline; styleColor: Qt.rgba(0, 0, 0, 0.35) }
        }

        // ---------- Calendario ----------
        Cristal {
            id: cal
            width: parent.width; y: reloj.height + 18
            readonly property real alto: root.mes ? 64 + 26 + 6 * 38 + 34 + notasDia.count * 32 + 52 : 182
            height: alto; moviendo: true
            Behavior on height { SpringAnimation { spring: 2.6; damping: 0.3; epsilon: 0.4 } }
            clip: true

            // Cabecera común
            RowLayout {
                x: 20; y: 16; width: parent.width - 40; spacing: 6
                Column { Layout.fillWidth: true; spacing: 1
                    Text { text: root.mes ? root.meses[root.mesNum].charAt(0).toUpperCase() + root.meses[root.mesNum].slice(1) + " " + root.mesAnio : root.tituloSemana
                        color: T.texto; font.family: T.fuente; font.pixelSize: 15; font.weight: Font.DemiBold }
                    Text { text: root.mes ? "Pulsa un día para ver sus notas" : root.corto(root.lunes) + " – " + root.corto(root.masDias(root.lunes, 6))
                        color: T.suave; font.family: T.fuente; font.pixelSize: 11 } }
                Flecha { texto: "‹"; onPulsado: { if (root.mes) { if (--root.mesNum < 0) { root.mesNum = 11; root.mesAnio-- } } else root.semana-- } }
                Flecha { texto: "›"; onPulsado: { if (root.mes) { if (++root.mesNum > 11) { root.mesNum = 0; root.mesAnio++ } } else root.semana++ } }
                Pildora { texto: root.mes ? "Semana" : "Mes"; onPulsado: root.mes ? root.cerrarMes() : root.abrirMes("") }
            }

            // Vista semana
            Item {
                x: 20; y: 64; width: parent.width - 40; height: 100
                opacity: root.mes ? 0 : 1; visible: opacity > 0; Behavior on opacity { NumberAnimation { duration: 200 } }
                Row {
                    id: filaSemana; width: parent.width; spacing: 4
                    Repeater {
                        model: 7
                        Dia { width: (filaSemana.width - 24) / 7; height: 60; fecha: root.masDias(root.lunes, index); letra: root.letras[index]
                              onPulsado: root.abrirMes(root.clave(fecha)) }
                    }
                }
                Text { y: 76; width: parent.width; text: root.proximo; color: T.suave; font.family: T.fuente; font.pixelSize: 12; elide: Text.ElideRight }
            }

            // Vista mes
            Item {
                x: 20; y: 64; width: parent.width - 40; height: parent.height - 64
                opacity: root.mes ? 1 : 0; visible: opacity > 0; Behavior on opacity { NumberAnimation { duration: 260 } }
                Row { id: letrasMes; width: parent.width
                    Repeater { model: root.letras
                        Text { width: letrasMes.width / 7; horizontalAlignment: Text.AlignHCenter; text: modelData; color: T.tenue; font.family: T.fuente; font.pixelSize: 11; font.weight: Font.DemiBold } } }
                Grid {
                    id: rejilla; y: 26; columns: 7; width: parent.width
                    readonly property date inicio: root.lunesDe(new Date(root.mesAnio, root.mesNum, 1))
                    Repeater {
                        model: 42
                        Dia { width: rejilla.width / 7; height: 38; fecha: root.masDias(rejilla.inicio, index); compacto: true
                              fuera: fecha.getMonth() !== root.mesNum; onPulsado: root.elegido = root.clave(fecha) }
                    }
                }
                Column {
                    y: rejilla.y + rejilla.height + 8; width: parent.width; spacing: 6
                    Text { text: { var d = root.deClave(root.elegido); return root.diasLargos[d.getDay()] + " " + d.getDate() + " de " + root.meses[d.getMonth()] }
                        color: T.texto; font.family: T.fuente; font.pixelSize: 13; font.weight: Font.DemiBold }
                    Repeater {
                        id: notasDia; model: root.notas[root.elegido] || []
                        Rectangle { width: parent.width; height: 26; radius: 13; color: Qt.rgba(1, 1, 1, 0.06)
                            Rectangle { x: 10; anchors.verticalCenter: parent.verticalCenter; width: 6; height: 6; radius: 3; color: T.acento }
                            Text { x: 24; width: parent.width - 54; anchors.verticalCenter: parent.verticalCenter; text: modelData; color: T.texto; font.family: T.fuente; font.pixelSize: 12; elide: Text.ElideRight }
                            Text { anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter; text: "✕"; color: xm.containsMouse ? T.acentoClaro : T.suave; font.pixelSize: 12
                                MouseArea { id: xm; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.borrarNota(root.elegido, index) } } }
                    }
                    RowLayout { width: parent.width; spacing: 6
                        Campo { id: campoNota; Layout.fillWidth: true; marcador: "Añadir nota a este día…"; onEnviar: { root.anadirNota(root.elegido, text); text = "" } }
                        Redondo { texto: "+"; onPulsado: { root.anadirNota(root.elegido, campoNota.text); campoNota.text = "" } } }
                }
            }
        }

        // ---------- Tarjetas de debajo: bajan y se desvanecen con el mes; suben con rebote al volver ----------
        Cristal {
            id: musica; width: parent.width; height: 112; moviendo: true
            y: cal.y + 182 + lienzo.hueco + (root.mes ? 90 : 0)
            opacity: root.mes ? 0 : 1; visible: opacity > 0.01
            Behavior on y { SequentialAnimation { PauseAnimation { duration: root.mes ? 0 : 60 } SpringAnimation { spring: 2.8; damping: 0.24; epsilon: 0.4 } } }
            Behavior on opacity { SequentialAnimation { PauseAnimation { duration: root.mes ? 0 : 60 } NumberAnimation { duration: 260 } } }

            Rectangle { id: caratula; x: 18; anchors.verticalCenter: parent.verticalCenter; width: 72; height: 72; radius: 16; color: Qt.rgba(1, 1, 1, 0.06); clip: true
                Image { anchors.fill: parent; source: root.jugador ? root.jugador.artUrl : ""; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(144, 144) }
                Text { anchors.centerIn: parent; visible: !root.jugador || !root.jugador.artUrl; text: "♪"; color: T.suave; font.pixelSize: 26 } }
            Column {
                anchors.left: caratula.right; anchors.leftMargin: 14; anchors.right: pausa.left; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter; spacing: 3
                Text { width: parent.width; text: root.jugador && root.jugador.track ? root.jugador.track : "Nada sonando"; color: T.texto; font.family: T.fuente; font.pixelSize: 14; font.weight: Font.DemiBold; elide: Text.ElideRight }
                Text { width: parent.width; text: root.jugador ? (root.jugador.artist || root.jugador.identity) : "Abre Spotify o un vídeo"; color: T.suave; font.family: T.fuente; font.pixelSize: 12; elide: Text.ElideRight }
                Item { width: 1; height: 6 }
                Barra { width: parent.width; height: 4; tono: T.acento; valor: root.jugador && root.jugador.length > 0 ? root.jugador.position / root.jugador.length : 0 }
            }
            Redondo { id: pausa; anchors.right: parent.right; anchors.rightMargin: 18; anchors.verticalCenter: parent.verticalCenter; tam: 42; principal: true
                texto: root.sonando ? "❚❚" : "▶"; enabled: !!root.jugador; onPulsado: root.jugador.PlayPause() }
        }

        Cristal {
            id: claude; width: parent.width; height: 168; moviendo: true
            y: cal.y + 182 + lienzo.hueco * 2 + 112 + (root.mes ? 150 : 0)
            opacity: root.mes ? 0 : 1; visible: opacity > 0.01
            Behavior on y { SequentialAnimation { PauseAnimation { duration: root.mes ? 0 : 170 } SpringAnimation { spring: 2.8; damping: 0.24; epsilon: 0.4 } } }
            Behavior on opacity { SequentialAnimation { PauseAnimation { duration: root.mes ? 0 : 170 } NumberAnimation { duration: 260 } } }

            Column {
                x: 18; y: 18; width: parent.width - 36; spacing: 12
                RowLayout { width: parent.width; spacing: 8
                    Campo { id: campoClaude; Layout.fillWidth: true; marcador: "Pregúntale a Claude…"; destello: true
                        Component.onCompleted: root.campoClaude = campoClaude
                        onEnviar: { root.preguntar(text); text = ""; focus = false } }
                    Redondo { texto: "↑"; principal: true; tam: 40; onPulsado: { root.preguntar(campoClaude.text); campoClaude.text = "" } } }
                Flow { width: parent.width; spacing: 6
                    Repeater { model: root.sugerencias
                        Pildora { texto: modelData.t; pequena: true; onPulsado: root.preguntar(modelData.p) } } }
                Text { width: parent.width; horizontalAlignment: Text.AlignRight; text: "Meta + Espacio"; color: T.tenue; font.family: T.fuente; font.pixelSize: 10; font.weight: Font.Medium }
            }
        }
    }

    // ================= Componentes =================
    component Dia: Item {
        id: dd
        property date fecha; property string letra: ""; property bool compacto: false; property bool fuera: false; signal pulsado
        readonly property string k: root.clave(fecha)
        readonly property bool esHoy: k === root.hoy
        readonly property bool sel: k === root.elegido
        opacity: fuera ? 0.35 : 1
        Rectangle {
            anchors.centerIn: parent; width: dd.compacto ? 32 : parent.width; height: dd.compacto ? 32 : parent.height; radius: dd.compacto ? 16 : 14
            color: dd.esHoy ? T.acento : (dm.containsMouse ? Qt.rgba(1, 1, 1, 0.08) : "transparent")
            border.width: dd.sel && !dd.esHoy ? 1.5 : 0; border.color: T.acento
            scale: dm.pressed ? 0.9 : 1; Behavior on scale { NumberAnimation { duration: 240; easing.type: Easing.OutBack } }
            Behavior on color { ColorAnimation { duration: 140 } }
        }
        Column {
            anchors.centerIn: parent; spacing: 3
            Text { visible: !dd.compacto; anchors.horizontalCenter: parent.horizontalCenter; text: dd.letra; color: dd.esHoy ? "#fff" : T.suave; font.family: T.fuente; font.pixelSize: 11 }
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: dd.fecha.getDate(); color: dd.esHoy ? "#fff" : T.texto; font.family: T.fuente; font.pixelSize: dd.compacto ? 12 : 15; font.weight: Font.DemiBold }
        }
        Rectangle { anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: dd.compacto ? 1 : 6
            width: 4; height: 4; radius: 2; color: dd.esHoy ? "#fff" : T.acento; visible: !!(root.notas[dd.k] && root.notas[dd.k].length) }
        MouseArea { id: dm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: dd.pulsado() }
    }
    component Flecha: Rectangle {
        id: f; property string texto; signal pulsado
        implicitWidth: 28; implicitHeight: 28; radius: 14; color: fm.containsMouse ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(1, 1, 1, 0.05)
        Text { anchors.centerIn: parent; anchors.verticalCenterOffset: -1; text: f.texto; color: T.texto; font.pixelSize: 18 }
        MouseArea { id: fm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: f.pulsado() }
    }
    component Pildora: Rectangle {
        id: p; property string texto; property bool pequena: false; signal pulsado
        implicitWidth: pt.implicitWidth + (pequena ? 22 : 26); implicitHeight: pequena ? 26 : 28; radius: height / 2
        color: pm.containsMouse ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(1, 1, 1, 0.06); border.width: 1; border.color: pm.containsMouse ? T.acento : T.borde
        scale: pm.pressed ? 0.94 : 1; Behavior on scale { NumberAnimation { duration: 240; easing.type: Easing.OutBack } }
        Text { id: pt; anchors.centerIn: parent; text: p.texto; color: T.texto; font.family: T.fuente; font.pixelSize: p.pequena ? 11 : 12; font.weight: Font.Medium }
        MouseArea { id: pm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: p.pulsado() }
    }
    component Redondo: Rectangle {
        id: r; property string texto; property bool principal: false; property real tam: 36; signal pulsado
        implicitWidth: tam; implicitHeight: tam; width: tam; height: tam; radius: tam / 2
        color: principal ? (rm.containsMouse ? T.acentoClaro : T.acento) : (rm.containsMouse ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(1, 1, 1, 0.07))
        opacity: enabled ? 1 : 0.5
        scale: rm.pressed ? 0.9 : 1; Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutBack } }
        Text { anchors.centerIn: parent; text: r.texto; color: "#fff"; font.family: T.fuente; font.pixelSize: r.tam * 0.38; font.weight: Font.Bold }
        MouseArea { id: rm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: r.pulsado() }
    }
    component Campo: QQC.TextField {
        id: c; property string marcador; property bool destello: false; signal enviar
        implicitHeight: 40; leftPadding: destello ? 38 : 16; rightPadding: 14
        placeholderText: marcador; placeholderTextColor: T.tenue; color: T.texto; font.family: T.fuente; font.pixelSize: 13
        selectByMouse: true; selectionColor: T.acento
        background: Rectangle { radius: 20; color: Qt.rgba(0, 0, 0, 0.25); border.width: 1; border.color: c.activeFocus ? T.acento : T.borde
            Behavior on border.color { ColorAnimation { duration: 160 } }
            Canvas { visible: c.destello; x: 14; anchors.verticalCenter: parent.verticalCenter; width: 14; height: 14
                onPaint: { var g = getContext("2d"), s = 7; g.reset(); g.fillStyle = T.acento; g.beginPath(); g.moveTo(s, 0)
                    g.quadraticCurveTo(s * 1.12, s * 0.88, 14, s); g.quadraticCurveTo(s * 1.12, s * 1.12, s, 14)
                    g.quadraticCurveTo(s * 0.88, s * 1.12, 0, s); g.quadraticCurveTo(s * 0.88, s * 0.88, s, 0); g.fill() } } }
        Keys.onReturnPressed: c.enviar(); Keys.onEnterPressed: c.enviar()
        Keys.onEscapePressed: c.focus = false
    }

    // Al apagar, cuando ya se han cerrado las ventanas, el widget se deshace en polvo (ver comun/Polvo.qml).
    Polvo { objetivo: root.fullRepresentationItem; retraso: 200 }
}

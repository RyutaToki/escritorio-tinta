// Escena del Anillo (pantalla completa, fondo transparente). Copia la simulación aprobada
// (.superpowers/brainstorm/…/anillo-simulacion.html): el anillo del reloj se enciende, las apps salen de él una tras
// otra y se colocan por fuera; la elegida queda a las 9 y su nombre va en grande dentro del anillo.
// Apps, categorías y fijadas: modelos de Kicker (los de Kickoff). Búsqueda: KRunner (apps, archivos, calculadora…).
import QtQuick
import QtQuick.Shapes
import org.kde.kirigami as Kirigami
import org.kde.plasma.private.kicker as Kicker
import org.kde.plasma.plasma5support as P5
import "comun/Tema.js" as T
import "Anillo.js" as A

Item {
    id: escena
    anchors.fill: parent

    property QtObject applet
    property alias campo: campo
    signal cerrado()
    signal abrirApps()

    readonly property real s: height > 0 ? height / 1080 : 1        // todo se diseñó a 1080 de alto
    readonly property var m: A.medidas(width, height)   // el semicírculo del reloj del escritorio
    property bool abierto: false
    property int cat: 0
    property int foco: 0
    property real acumulado: 0
    property string consulta: ""

    // ---------- Modelos ----------
    Kicker.AppsModel { id: todas; autoPopulate: true; flat: true; sorted: true; showSeparators: false; appletInterface: escena.applet }
    Kicker.AppsModel { id: arbol; autoPopulate: true; flat: false; sorted: true; showSeparators: false; showTopLevelItems: false
                       appletInterface: escena.applet; onCountChanged: escena.rehacerCats() }
    Kicker.KAStatsFavoritesModel { id: fijadas }
    Kicker.RunnerModel { id: buscador; appletInterface: escena.applet; mergeResults: true; favoritesModel: fijadas }

    function prepararFavoritos(plasmoide) {
        fijadas.initForClient("org.tinta.anillo.favoritos")
        if (!plasmoide.configuration.favoritosPortados) {
            if (fijadas.count < 1)
                fijadas.portOldFavorites(["firefox.desktop", "org.kde.dolphin.desktop", "tinta-claude.desktop", "org.kde.konsole.desktop",
                                          "steam.desktop", "tatakai.desktop", "com.github.th-ch.youtube-music.desktop", "coachdex.desktop"])
            plasmoide.configuration.favoritosPortados = true
        }
    }

    // Categorías: Todas, Fijadas y las de KDE que tengan algo
    property var cats: []
    function rehacerCats() {
        var c = [{ nombre: "Todas", modelo: todas }, { nombre: "Fijadas", modelo: fijadas }]
        for (var i = 0; i < arbol.count; i++) {
            var sub = arbol.modelForRow(i)
            if (sub && sub.count > 0) c.push({ nombre: arbol.labelForRow(i), modelo: sub })
        }
        cats = c
    }
    // Secciones (Gráficos, Juegos…): Intro o clic en una entra; ←, Retroceso o clic en la miga vuelven.
    // pila = [{ modelo, nombre, fila }] de las secciones abiertas (fila: dónde estaba el foco al entrar).
    property var pila: []
    readonly property var modelo: consulta.length > 0 ? (buscador.count > 0 ? buscador.modelForRow(0) : null)
                                : pila.length > 0 ? pila[pila.length - 1].modelo
                                : (cats[cat] ? cats[cat].modelo : null)
    property int focoAlVolver: 0
    onModeloChanged: { foco = focoAlVolver; focoAlVolver = 0; abrirApps() }
    onCatChanged: pila = []
    onConsultaChanged: pila = []

    readonly property Item elegido: { apps.count; escena.foco; escena.modelo; return apps.itemAt(escena.foco) }

    // ---------- Acciones ----------
    function abrir() {
        pila = []; rehacerCats(); campo.text = ""; cat = 0; foco = 0; acumulado = 0
        ahora = new Date()
        abierto = true; abrirApps(); campo.forceActiveFocus()
    }
    function cerrar() { if (!abierto) return; abierto = false; salida.restart() }
    function reiniciar() { abierto = false; salida.stop() }
    Timer { id: salida; interval: 180; onTriggered: escena.cerrado() }   // deja ver cómo vuelven al anillo

    function mover(paso) { foco = A.mover(foco, modelo ? modelo.count : 0, paso) }
    function cambiarCat(paso) { if (consulta.length === 0) cat = A.ciclo(cat, cats.length, paso) }
    function lanzar(fila) {
        if (!modelo || modelo.count === 0) return
        if (fila === undefined) fila = foco
        var item = apps.itemAt(fila)
        if (item && item.seccion) { entrar(fila, item.nombre); return }
        modelo.trigger(fila, "", null)
        cerrar()
    }
    function entrar(fila, nombre) {
        var sub = modelo.modelForRow(fila)
        if (!sub || sub.count === 0) return
        pila = pila.concat([{ modelo: sub, nombre: nombre, fila: fila }])
    }
    function volver() {
        if (pila.length === 0) return false
        focoAlVolver = pila[pila.length - 1].fila
        pila = pila.slice(0, -1)
        return true
    }
    P5.DataSource { id: ex; engine: "executable"; onNewData: (src) => disconnectSource(src) }
    function sistema(orden) { cerrar(); ex.connectSource(orden + " # " + Date.now()) }

    // ---------- Velo y clics fuera ----------
    MouseArea { anchors.fill: parent; onClicked: escena.cerrar() }
    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: (ev) => { var r = A.rodar(escena.acumulado, ev.angleDelta.y); escena.acumulado = r.acumulado; if (r.pasos) escena.mover(r.pasos) }
    }
    Shape {
        anchors.fill: parent
        opacity: escena.abierto ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
        ShapePath {
            strokeWidth: -1
            fillGradient: RadialGradient {
                centerX: escena.m.cx; centerY: escena.m.cy; focalX: escena.m.cx; focalY: escena.m.cy
                centerRadius: 760 * escena.s; focalRadius: 0
                GradientStop { position: 0; color: Qt.rgba(0, 0, 0, 0.05) }
                GradientStop { position: 0.75; color: Qt.rgba(0, 0, 0, 0.42) }
                GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0.42) }
            }
            startX: 0; startY: 0
            PathLine { x: escena.width; y: 0 }
            PathLine { x: escena.width; y: escena.height }
            PathLine { x: 0; y: escena.height }
            PathLine { x: 0; y: 0 }
        }
    }
    // Dentro del anillo, cristal: KWin ya desenfoca lo que hay detrás de la ventana (la hora del reloj de debajo no se
    // lee), y encima va el tinte de cristal de Tinta con su borde, como los desplegables y el panel de avisos.
    Rectangle {
        x: escena.m.cx - escena.m.radio; y: escena.m.cy - escena.m.radio
        width: 2 * escena.m.radio; height: width; radius: width / 2
        color: T.cristal
        border.width: 1; border.color: T.borde
        opacity: escena.abierto ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 200 } }
    }

    // ---------- Anillo encendido (medidas de org.tinta.reloj/Esfera.qml) ----------
    // Con Shapes (los pinta la gráfica): el Canvas con sombras tardaba ~0,7 s en cada apertura.
    readonly property real u: (m.radio / 0.46) / 100
    // La esfera del reloj lateral (org.tinta.reloj) dentro del menú: marcas de las horas pasadas, punto de la hora
    // y la hora con la fecha arriba del centro. Se pone en hora al abrir y cada 5 s mientras está abierto.
    property date ahora: new Date()
    Timer { interval: 5000; repeat: true; running: escena.abierto; onTriggered: escena.ahora = new Date() }
    readonly property real fraccion: A.fraccion12(ahora.getHours(), ahora.getMinutes())
    readonly property var puntoHora: A.puntoReloj(A.posHora(ahora.getHours(), ahora.getMinutes()), m)
    Item {
        anchors.fill: parent
        opacity: escena.abierto ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
        // El mismo diseño que org.tinta.reloj: pista fina, arco naranja de las 12 a la hora actual, puntitos de los
        // cuartos y rayitas crema de las horas (más largas cada 3 h).
        readonly property real aIni: A.anguloReloj(1) * 180 / Math.PI
        readonly property real aHora: A.anguloReloj(A.posHora(escena.ahora.getHours(), escena.ahora.getMinutes())) * 180 / Math.PI
        readonly property real aCero: A.anguloReloj(0) * 180 / Math.PI
        Shape {
            id: aro
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {   // pista
                strokeColor: Qt.rgba(243 / 255, 239 / 255, 233 / 255, 0.18); strokeWidth: 0.35 * escena.u; fillColor: "transparent"
                PathAngleArc { centerX: escena.m.cx; centerY: escena.m.cy; radiusX: escena.m.radio; radiusY: escena.m.radio
                               startAngle: aro.parent.aIni; sweepAngle: aro.parent.aCero - aro.parent.aIni }
            }
            ShapePath {   // brillo del arco recorrido
                strokeColor: Qt.rgba(226 / 255, 88 / 255, 44 / 255, 0.22); strokeWidth: 2.2 * escena.u; fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                PathAngleArc { centerX: escena.m.cx; centerY: escena.m.cy; radiusX: escena.m.radio; radiusY: escena.m.radio
                               startAngle: aro.parent.aHora; sweepAngle: aro.parent.aCero - aro.parent.aHora }
            }
            ShapePath {   // arco recorrido
                strokeColor: T.acento; strokeWidth: 0.55 * escena.u; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                PathAngleArc { centerX: escena.m.cx; centerY: escena.m.cy; radiusX: escena.m.radio; radiusY: escena.m.radio
                               startAngle: aro.parent.aHora; sweepAngle: aro.parent.aCero - aro.parent.aHora }
            }
        }
        Repeater {   // cuartos de hora
            model: 45
            delegate: Rectangle {
                required property int index
                readonly property var p: A.puntoReloj(index / 44, { cx: escena.m.cx, cy: escena.m.cy, radio: escena.m.radio - 1.6 * escena.u })
                visible: index % 4 !== 0
                width: 0.44 * escena.u; height: width; radius: width / 2
                x: p.x - width / 2; y: p.y - height / 2
                color: Qt.rgba(243 / 255, 239 / 255, 233 / 255, 0.28)
            }
        }
        Repeater {   // 12 horas, de arriba (las 12) abajo (las 11)
            model: 12
            delegate: Shape {
                id: marca
                required property int index
                readonly property bool larga: index % 3 === 0
                readonly property bool on: A.encendida(index, escena.fraccion)
                readonly property real a: A.anguloReloj(index / 11)
                readonly property real r1: escena.m.radio - 1.1 * escena.u
                readonly property real r2: escena.m.radio - (larga ? 4.2 : 2.6) * escena.u
                anchors.fill: parent
                ShapePath {
                    strokeColor: Qt.rgba(243 / 255, 239 / 255, 233 / 255, marca.on ? 0.9 : 0.45)
                    strokeWidth: (marca.larga ? 0.55 : 0.35) * escena.u; capStyle: ShapePath.RoundCap
                    startX: escena.m.cx + marca.r1 * Math.cos(marca.a); startY: escena.m.cy + marca.r1 * Math.sin(marca.a)
                    PathLine { x: escena.m.cx + marca.r2 * Math.cos(marca.a); y: escena.m.cy + marca.r2 * Math.sin(marca.a) }
                }
            }
        }
    }
    // Punto luminoso de la hora (como en el reloj del escritorio)
    Rectangle {
        readonly property real d: 2 * escena.u
        width: d; height: d; radius: d / 2; color: T.acento
        x: escena.puntoHora.x - d / 2; y: escena.puntoHora.y - d / 2
        opacity: escena.abierto ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 300 } }
        Rectangle { anchors.centerIn: parent; width: parent.width * 1.9; height: width; radius: width / 2; color: T.acento; opacity: 0.25; z: -1 }
    }
    // Marca de la app elegida, a las 9: crema y discreta para no confundirse con la hora
    Rectangle {
        width: 12 * escena.s; height: width; radius: width / 2; color: T.texto
        x: escena.m.cx - escena.m.radio - width / 2; y: escena.m.cy - height / 2
        opacity: escena.abierto ? 1 : 0; scale: escena.abierto ? 1 : 0.3
        Behavior on opacity { NumberAnimation { duration: 300 } }
        Behavior on scale { NumberAnimation { duration: 500; easing.type: Easing.OutBack } }
        Rectangle { anchors.centerIn: parent; width: parent.width * 2.2; height: width; radius: width / 2; color: T.texto; opacity: 0.15; z: -1 }
    }

    // ---------- Apps ----------
    Repeater {
        id: apps
        model: escena.modelo
        delegate: Item {
            id: b
            required property int index
            required property var model
            readonly property string nombre: model.display || ""
            readonly property bool seccion: model.hasChildren === true
            readonly property string descripcion: model.description || (seccion ? "Sección · Intro para entrar" : "")
            readonly property bool esFoco: index === escena.foco
            readonly property var p: A.puesto(index, escena.foco, escena.foco, escena.m)
            property bool fuera: false
            readonly property bool ver: escena.abierto && fuera
            readonly property real lado: 76 * escena.s
            // Recogida: sobre el anillo, en su ángulo
            readonly property real ang: p.grados * Math.PI / 180
            x: (ver ? p.x : escena.m.cx + (escena.m.radio - 10) * Math.cos(ang)) - width / 2
            y: (ver ? p.y : escena.m.cy + (escena.m.radio - 10) * Math.sin(ang)) - height / 2
            width: lado; height: lado
            scale: ver ? p.escala : 0.4
            opacity: ver ? p.opacidad : 0
            visible: opacity > 0.01
            Behavior on x { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
            Behavior on y { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
            Behavior on opacity { NumberAnimation { duration: 200 } }

            // Salen escalonadas desde la elegida hacia los extremos
            Timer { id: espera; interval: Math.min(8, Math.abs(b.index - escena.foco)) * 18; onTriggered: b.fuera = true }
            Connections { target: escena; function onAbrirApps() { b.fuera = false; espera.restart() } }
            Component.onCompleted: if (escena.abierto) espera.restart()

            Rectangle {   // halo de la elegida
                anchors.centerIn: parent; width: parent.width + 26 * escena.s; height: width; radius: width / 2
                color: T.acento; opacity: b.esFoco ? 0.18 : 0
                Behavior on opacity { NumberAnimation { duration: 250 } }
            }
            Rectangle {
                anchors.fill: parent; radius: 22 * escena.s
                color: b.esFoco ? "#2c2530" : Qt.rgba(34 / 255, 31 / 255, 37 / 255, 0.86)
                border.width: b.esFoco ? 3 * escena.s : 1
                border.color: b.esFoco ? T.acento : Qt.rgba(1, 1, 1, 0.08)
                Behavior on color { ColorAnimation { duration: 250 } }
            }
            Kirigami.Icon {
                anchors.centerIn: parent; width: 48 * escena.s; height: width
                source: b.model.decoration
                active: zona.containsMouse
            }
            Rectangle {   // las secciones llevan una pestañita naranja: se entra en ellas
                visible: b.seccion
                anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.margins: -3 * escena.s
                width: 22 * escena.s; height: width; radius: width / 2; color: T.acento
                Text { anchors.centerIn: parent; text: "›"; color: "white"; font.pixelSize: 16 * escena.s; font.bold: true }
            }
            Text {   // nombre al pasar por encima (a la izquierda del icono)
                anchors.right: parent.left; anchors.rightMargin: 16 * escena.s; anchors.verticalCenter: parent.verticalCenter
                text: b.nombre; color: T.texto; font.family: T.fuente; font.pixelSize: 15 * escena.s
                style: Text.Raised; styleColor: Qt.rgba(0, 0, 0, 0.6)
                opacity: zona.containsMouse && !b.esFoco ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 200 } }
            }
            MouseArea {
                id: zona
                anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                onClicked: b.esFoco ? escena.lanzar(b.index) : (escena.foco = b.index)
            }
        }
    }

    // ---------- Hora y fecha, encima del centro (horas en contorno crema, minutos en naranja) ----------
    Column {
        // justo a la derecha de la marca de las 3, que cruza esta altura del anillo
        x: Math.max(centro.x, A.puntoReloj(3 / 11, escena.m).x + 26 * escena.s)
        anchors.bottom: centro.top; anchors.bottomMargin: 26 * escena.s
        opacity: escena.abierto ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 220 } }
        readonly property var hm: A.horaReloj(escena.ahora)
        Row {
            Text {
                text: parent.parent.hm.hh + ":"; color: "transparent"
                style: Text.Outline; styleColor: T.texto
                font.family: T.reloj; font.weight: Font.DemiBold; font.pixelSize: 40 * escena.s
            }
            Text {
                text: parent.parent.hm.mm; color: T.acento
                font.family: T.reloj; font.weight: Font.DemiBold; font.pixelSize: 40 * escena.s
            }
        }
        Text {
            text: A.fechaReloj(escena.ahora); color: T.suave
            font.family: T.fuente; font.pixelSize: 13 * escena.s; font.letterSpacing: 4 * escena.s
        }
    }

    // ---------- Centro: nombre, búsqueda, categorías y apagado ----------
    Column {
        id: centro
        x: escena.m.cx - escena.m.radio + 34 * escena.s + (escena.abierto ? 0 : 30 * escena.s)
        y: escena.m.cy - 210 * escena.s
        width: escena.m.radio - 60 * escena.s
        spacing: 0
        opacity: escena.abierto ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 220 } }
        Behavior on x { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }

        Text {   // miga: dónde estás (clic para volver)
            width: parent.width; bottomPadding: 6 * escena.s
            visible: escena.pila.length > 0
            text: "‹  " + escena.pila.map(function (p) { return p.nombre }).join("  ›  ")
            color: T.acentoClaro; font.family: T.fuente; font.pixelSize: 16 * escena.s; font.weight: Font.DemiBold
            elide: Text.ElideRight
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { escena.volver(); campo.forceActiveFocus() } }
        }
        Text {
            width: parent.width
            text: escena.elegido ? escena.elegido.nombre : "Nada"
            color: T.texto; font.family: T.reloj; font.weight: Font.DemiBold; font.pixelSize: 54 * escena.s
            font.letterSpacing: -1 * escena.s; lineHeight: 1.0
            wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight
            style: Text.Raised; styleColor: Qt.rgba(0, 0, 0, 0.5)
        }
        Text {
            width: parent.width; topPadding: 10 * escena.s
            text: escena.elegido ? escena.elegido.descripcion : "Prueba con otra palabra"
            color: T.suave; font.family: T.fuente; font.pixelSize: 17 * escena.s; elide: Text.ElideRight
        }
        Item { width: 1; height: 30 * escena.s }
        // Buscador en píldora
        Rectangle {
            width: parent.width; height: 50 * escena.s; radius: height / 2
            color: Qt.rgba(28 / 255, 26 / 255, 30 / 255, 0.7)
            border.width: campo.text.length > 0 ? 2 : 1
            border.color: campo.text.length > 0 ? T.acento : Qt.rgba(1, 1, 1, 0.08)
            Kirigami.Icon {
                id: lupa
                x: 18 * escena.s; anchors.verticalCenter: parent.verticalCenter
                width: 20 * escena.s; height: width; source: "search"; color: campo.text.length > 0 ? T.acento : T.suave; isMask: true
            }
            TextInput {
                id: campo
                anchors { left: lupa.right; leftMargin: 12 * escena.s; right: parent.right; rightMargin: 18 * escena.s; verticalCenter: parent.verticalCenter }
                color: T.texto; selectionColor: T.acento; font.family: T.fuente; font.pixelSize: 17 * escena.s
                clip: true; focus: true
                onTextChanged: { escena.consulta = text; buscador.query = text }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: campo.text.length === 0
                    text: "Escribe para buscar…"; color: T.suave; font: campo.font
                }
                Keys.onPressed: (e) => {
                    if (e.key === Qt.Key_Down) { escena.mover(1); e.accepted = true }
                    else if (e.key === Qt.Key_Up) { escena.mover(-1); e.accepted = true }
                    else if (e.key === Qt.Key_PageDown) { escena.mover(5); e.accepted = true }
                    else if (e.key === Qt.Key_PageUp) { escena.mover(-5); e.accepted = true }
                    else if (e.key === Qt.Key_Right && campo.text.length === 0) {
                        if (escena.elegido && escena.elegido.seccion) escena.lanzar(); else if (escena.pila.length === 0) escena.cambiarCat(1)
                        e.accepted = true }
                    else if (e.key === Qt.Key_Left && campo.text.length === 0) { if (!escena.volver()) escena.cambiarCat(-1); e.accepted = true }
                    else if (e.key === Qt.Key_Backspace && campo.text.length === 0) { escena.volver(); e.accepted = true }
                    else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { escena.lanzar(); e.accepted = true }
                    else if (e.key === Qt.Key_Escape) { escena.cerrar(); e.accepted = true }
                }
            }
        }
        Item { width: 1; height: 18 * escena.s }
        // Categorías (←/→)
        Flow {
            width: parent.width; spacing: 8 * escena.s
            opacity: escena.consulta.length > 0 ? 0.35 : 1
            Repeater {
                model: escena.cats
                delegate: Rectangle {
                    required property var modelData
                    required property int index
                    readonly property bool on: index === escena.cat
                    width: et.implicitWidth + 28 * escena.s; height: 32 * escena.s; radius: height / 2
                    color: on ? T.acento : Qt.rgba(1, 1, 1, zp.containsMouse ? 0.1 : 0.05)
                    Behavior on color { ColorAnimation { duration: 200 } }
                    Text { id: et; anchors.centerIn: parent; text: modelData.nombre; color: parent.on ? "white" : T.suave
                           font.family: T.fuente; font.pixelSize: 14 * escena.s; font.weight: parent.on ? Font.DemiBold : Font.Normal }
                    MouseArea { id: zp; anchors.fill: parent; hoverEnabled: true; onClicked: { campo.text = ""; escena.pila = []; escena.cat = index; campo.forceActiveFocus() } }
                }
            }
        }
        Item { width: 1; height: 26 * escena.s }
        // Apagado
        Row {
            spacing: 10 * escena.s
            Repeater {
                model: [
                    { icono: "system-lock-screen", texto: "Bloquear", orden: "loginctl lock-session" },
                    { icono: "system-suspend", texto: "Suspender", orden: "systemctl suspend" },
                    { icono: "system-reboot", texto: "Reiniciar", orden: "qdbus6 org.kde.LogoutPrompt /LogoutPrompt org.kde.LogoutPrompt.promptReboot" },
                    { icono: "system-shutdown", texto: "Apagar", orden: "qdbus6 org.kde.LogoutPrompt /LogoutPrompt org.kde.LogoutPrompt.promptShutDown" }
                ]
                delegate: Rectangle {
                    required property var modelData
                    required property int index
                    readonly property bool rojo: index === 3
                    width: 44 * escena.s; height: width; radius: 14 * escena.s
                    color: rojo ? Qt.rgba(226 / 255, 88 / 255, 44 / 255, zb.containsMouse ? 0.35 : 0.2)
                                : Qt.rgba(28 / 255, 26 / 255, 30 / 255, zb.containsMouse ? 0.95 : 0.7)
                    border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.08)
                    Kirigami.Icon { anchors.centerIn: parent; width: 19 * escena.s; height: width; source: modelData.icono
                                    isMask: true; color: parent.rojo ? T.acentoClaro : T.texto }
                    MouseArea { id: zb; anchors.fill: parent; hoverEnabled: true; onClicked: escena.sistema(modelData.orden) }
                    Text { anchors.top: parent.bottom; anchors.topMargin: 6 * escena.s; anchors.horizontalCenter: parent.horizontalCenter
                           text: modelData.texto; color: T.suave; font.family: T.fuente; font.pixelSize: 12 * escena.s
                           opacity: zb.containsMouse ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 150 } } }
                }
            }
        }
    }
}

// El muñequito de Claude en píxeles, con vida propia: respira, parpadea, mira a los lados y,
// según el ánimo, camina sin moverse del sitio (pensando) o salta y saluda (contento).
//   Clawd { lado: 40; animo: "reposo" | "pensando" | "contento" }
import QtQuick

Item {
    id: m
    property real lado: 40
    property string animo: "reposo"
    property color tono: "#d97757"
    property color ojos: "#1b1210"
    readonly property real u: lado / 10          // un «píxel» del dibujo (rejilla de 10 × 8)
    readonly property bool pensando: animo === "pensando"
    readonly property bool contento: animo === "contento"
    readonly property bool pasos: lado < 50          // pequeño: respira/trota a pasos de píxel (ahorra CPU)
    width: lado; height: u * 9.5                 // 8 de dibujo + margen para los saltos

    // ---------- salto / respiración: mueve todo el dibujo ----------
    Item {
        id: sprite
        width: m.lado; height: m.u * 8
        y: m.u * 1.5
        transformOrigin: Item.Bottom

        SequentialAnimation on y {            // respirar (reposo) o trotar (pensando)
            running: m.visible && !m.pasos && !salto.running; loops: Animation.Infinite
            NumberAnimation { to: m.u * (m.pensando ? 0.6 : 1.1); duration: m.pensando ? 170 : 1300; easing.type: Easing.InOutSine }
            NumberAnimation { to: m.u * 1.5; duration: m.pensando ? 170 : 1300; easing.type: Easing.InOutSine }
        }
        SequentialAnimation on rotation {     // se balancea al pensar
            running: m.visible && !m.pasos && m.pensando; loops: Animation.Infinite
            NumberAnimation { to: 4; duration: 340; easing.type: Easing.InOutSine }
            NumberAnimation { to: -4; duration: 340; easing.type: Easing.InOutSine }
        }
        // Versión a pasos (Clawd pequeño de la isla, siempre a la vista): mismo ritmo y amplitud, pero solo los
        // fotogramas que cambian el dibujo. La animación suave redibujaba 60 veces por segundo para moverlo < 1 px.
        SequentialAnimation {
            running: m.visible && m.pasos && !salto.running; loops: Animation.Infinite
            PropertyAction { target: sprite; property: "y"; value: Math.round(m.u * (m.pensando ? 0.6 : 1.1)) }
            PauseAnimation { duration: m.pensando ? 170 : 1300 }
            PropertyAction { target: sprite; property: "y"; value: Math.round(m.u * 1.5) }
            PauseAnimation { duration: m.pensando ? 170 : 1300 }
        }
        SequentialAnimation {
            running: m.visible && m.pasos && m.pensando; loops: Animation.Infinite
            onRunningChanged: if (!running) sprite.rotation = 0
            PropertyAction { target: sprite; property: "rotation"; value: 4 }  PauseAnimation { duration: 170 }
            PropertyAction { target: sprite; property: "rotation"; value: 0 }  PauseAnimation { duration: 170 }
            PropertyAction { target: sprite; property: "rotation"; value: -4 } PauseAnimation { duration: 170 }
            PropertyAction { target: sprite; property: "rotation"; value: 0 }  PauseAnimation { duration: 170 }
        }
        SequentialAnimation {                 // salto alegre
            id: salto; loops: 2
            NumberAnimation { target: sprite; property: "y"; to: 0; duration: 180; easing.type: Easing.OutQuad }
            NumberAnimation { target: sprite; property: "y"; to: m.u * 1.5; duration: 220; easing.type: Easing.OutBounce }
        }
        Connections { target: m; function onAnimoChanged() { sprite.rotation = 0; if (m.contento) { salto.restart(); saludo.restart() } } }

        // cuerpo
        Pix { gx: 1; gy: 0; gw: 8; gh: 6 }
        // brazos (el derecho saluda)
        Pix { gx: 0; gy: 3; gw: 1; gh: 2 }
        Pix { id: brazoD; gx: 9; gy: 3; gw: 1; gh: 2; transformOrigin: Item.BottomLeft }
        SequentialAnimation {
            id: saludo; loops: 3
            NumberAnimation { target: brazoD; property: "gy"; to: 1; duration: 140; easing.type: Easing.OutQuad }
            NumberAnimation { target: brazoD; property: "gy"; to: 3; duration: 160; easing.type: Easing.InQuad }
        }
        // patas: al pensar se alternan por parejas
        Pix { id: p1; gx: 1; gy: 6; gw: 1; gh: 2 }
        Pix { id: p2; gx: 3; gy: 6; gw: 1; gh: 2 }
        Pix { id: p3; gx: 6; gy: 6; gw: 1; gh: 2 }
        Pix { id: p4; gx: 8; gy: 6; gw: 1; gh: 2 }
        SequentialAnimation {
            running: m.visible && m.pensando; loops: Animation.Infinite
            onRunningChanged: if (!running) { p1.gh = 2; p2.gh = 2; p3.gh = 2; p4.gh = 2 }
            ParallelAnimation { PropertyAction { target: p1; property: "gh"; value: 1 } PropertyAction { target: p3; property: "gh"; value: 1 }
                                PropertyAction { target: p2; property: "gh"; value: 2 } PropertyAction { target: p4; property: "gh"; value: 2 } }
            PauseAnimation { duration: 170 }
            ParallelAnimation { PropertyAction { target: p1; property: "gh"; value: 2 } PropertyAction { target: p3; property: "gh"; value: 2 }
                                PropertyAction { target: p2; property: "gh"; value: 1 } PropertyAction { target: p4; property: "gh"; value: 1 } }
            PauseAnimation { duration: 170 }
        }
        // ojos: parpadean y miran a los lados
        Item {
            id: mirada; width: parent.width; height: parent.height
            Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
            Rectangle { id: o1; x: m.u * 2; y: m.u * 1; width: m.u; height: m.u * 2; color: m.ojos; antialiasing: false; transformOrigin: Item.Center }
            Rectangle { id: o2; x: m.u * 7; y: m.u * 1; width: m.u; height: m.u * 2; color: m.ojos; antialiasing: false; transformOrigin: Item.Center }
        }
        SequentialAnimation {
            id: parpadeo
            ParallelAnimation { NumberAnimation { target: o1; property: "scale"; to: 0.15; duration: 70 } NumberAnimation { target: o2; property: "scale"; to: 0.15; duration: 70 } }
            ParallelAnimation { NumberAnimation { target: o1; property: "scale"; to: 1; duration: 90 } NumberAnimation { target: o2; property: "scale"; to: 1; duration: 90 } }
        }
    }
    Timer { interval: 2600; running: m.visible; repeat: true
        onTriggered: { interval = 1800 + Math.random() * 3200; parpadeo.restart()
            if (!m.pensando && Math.random() < 0.35) { mirada.x = (Math.random() < 0.5 ? -1 : 1) * m.u * 0.6; volver.restart() } } }
    Timer { id: volver; interval: 900; onTriggered: mirada.x = 0 }
    // de vez en cuando, en reposo, da un saltito
    Timer { interval: 9000; running: m.visible && m.animo === "reposo"; repeat: true
        onTriggered: if (Math.random() < 0.4) salto.restart() }

    component Pix: Rectangle {
        property real gx; property real gy; property real gw; property real gh
        x: gx * m.u; y: gy * m.u; width: gw * m.u; height: gh * m.u
        color: m.tono; antialiasing: false
    }
}

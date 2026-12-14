// Sección Rendimiento de Cima: CPU, RAM, GPU, red, disco y batería (o los botones de limpieza en un sobremesa).
import QtQuick
import QtQuick.Layouts
import org.kde.ksysguard.sensors as Sensors
import "comun"
import "comun/Tema.js" as T
import "Cima.js" as C

Item {
    id: r
    property var cima
    readonly property int ritmo: T.portatil ? 3000 : 1500
    readonly property bool vivo: r.visible

    component S: Sensors.Sensor { updateRateLimit: r.ritmo; enabled: r.vivo }
    S { id: sCpu; sensorId: "cpu/all/usage" }
    S { id: sTemp; sensorId: "cpu/all/averageTemperature" }
    S { id: sRamU; sensorId: "memory/physical/used" }
    S { id: sRamT; sensorId: "memory/physical/total" }
    S { id: sSwap; sensorId: "memory/swap/used" }
    S { id: sGpuT; sensorId: "gpu/gpu0/temperature" }
    S { id: sBaja; sensorId: "network/all/download" }
    S { id: sSube; sensorId: "network/all/upload" }
    S { id: sDiscoP; sensorId: "disk/all/usedPercent" }
    S { id: sDiscoU; sensorId: "disk/all/used" }
    S { id: sDiscoT; sensorId: "disk/all/total" }
    S { id: sLee; sensorId: "disk/all/read" }
    S { id: sEscribe; sensorId: "disk/all/write" }

    function num(s) { var v = Number(s.value); return (s.value === undefined || s.value === null || isNaN(v)) ? NaN : v }
    function pct(v) { return isNaN(v) ? "—" : Math.round(v) + " %" }
    function grados(v) { return isNaN(v) || v <= 0 ? "" : Math.round(v) + " °C" }
    function gb(b) { return isNaN(b) ? "—" : (b / 1073741824).toFixed(1).replace(".", ",") + " GB" }
    function velocidad(s) { var v = r.num(s); return isNaN(v) ? "—" : C.bytesLegibles(v) + "/s" }

    // GPU (tinta-limpiar gpu) y datos de tinta-sistema
    property real gpuUso: NaN
    property real vramU: NaN
    property real vramT: NaN
    property var sistema: ({ cpu: "", red: { tipo: "", nombre: "", senal: null }, proceso: { nombre: "", kb: 0 }, bateria: { hay: false } })
    property var histCpu: []
    property var histGpu: []
    property string aviso: ""
    Connections {
        target: r.cima
        function onSalida(orden, texto) {
            texto = texto.trim()
            if (orden.indexOf("tinta-limpiar gpu #") === 0) {
                var p = texto.split(" "); r.gpuUso = Number(p[0]); r.vramU = Number(p[1]); r.vramT = Number(p[2])
                var h = r.histGpu.slice(); h.push(r.gpuUso || 0); if (h.length > 16) h.shift(); r.histGpu = h
            } else if (orden.indexOf("tinta-sistema #") === 0) {
                try { r.sistema = JSON.parse(texto) } catch (e) {}
            } else if (orden.indexOf("tinta-limpiar memoria #") === 0 || orden.indexOf("tinta-limpiar cache #") === 0) {
                var kb = Number(texto) || 0
                r.aviso = "Liberados " + (kb / 1048576 >= 0.1 ? (kb / 1048576).toFixed(1).replace(".", ",") + " GB" : Math.round(kb / 1024) + " MB")
                quitarAviso.restart()
            }
        }
    }
    Timer {
        interval: r.ritmo; running: r.vivo; repeat: true; triggeredOnStart: true
        onTriggered: {
            r.cima.orden("tinta-limpiar gpu")
            var v = r.num(sCpu); if (isNaN(v)) return
            var h = r.histCpu.slice(); h.push(v); if (h.length > 16) h.shift(); r.histCpu = h
        }
    }
    Timer { interval: T.portatil ? 10000 : 5000; running: r.vivo; repeat: true; triggeredOnStart: true
        onTriggered: r.cima.orden("tinta-sistema") }
    Timer { id: quitarAviso; interval: 3000; onTriggered: r.aviso = "" }

    component Dato: Item {
        property string izq; property string der
        width: parent ? parent.width : 0; height: 17
        Text { text: parent.izq; color: T.suave; font.family: T.fuente; font.pixelSize: 11; elide: Text.ElideRight
            width: parent.width - derTxt.implicitWidth - 8 }
        Text { id: derTxt; anchors.right: parent.right; text: parent.der; color: T.suave; font.family: T.fuente; font.pixelSize: 11 }
    }
    component Valor: Text { color: T.acentoClaro; font.family: T.fuente; font.pixelSize: 15; font.weight: Font.DemiBold }
    component Barrita: Barra { width: parent ? parent.width : 0; height: 5 }

    GridLayout {
        anchors.fill: parent; columns: 3; rowSpacing: 8; columnSpacing: 8

        Tarjeta {
            Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 1; Layout.preferredHeight: 1
            titulo: "CPU"; derecha: [ Valor { text: r.pct(r.num(sCpu)) } ]
            Column { width: parent.width; spacing: 6
                Grafica { width: parent.width; height: 40; valores: r.histCpu }
                Dato { izq: r.sistema.cpu || "Procesador"; der: r.grados(r.num(sTemp)) } }
        }
        Tarjeta {
            Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 1; Layout.preferredHeight: 1
            titulo: "RAM"; derecha: [ Valor { text: r.gb(r.num(sRamU)) } ]
            Column { width: parent.width; spacing: 6
                Item { width: 1; height: 4 }
                Barrita { valor: r.num(sRamT) > 0 ? r.num(sRamU) / r.num(sRamT) : 0 }
                Dato { izq: "de " + r.gb(r.num(sRamT)); der: "Swap " + r.gb(r.num(sSwap)) }
                Dato { izq: "Más usa"; der: r.sistema.proceso.nombre ? r.sistema.proceso.nombre + " " + r.gb(r.sistema.proceso.kb * 1024) : "—" } }
        }
        Tarjeta {
            Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 1; Layout.preferredHeight: 1
            titulo: "GPU"; derecha: [ Valor { text: r.pct(r.gpuUso); color: T.gpu } ]
            Column { width: parent.width; spacing: 6
                Grafica { width: parent.width; height: 40; valores: r.histGpu; tono: T.gpu }
                Dato { izq: isNaN(r.vramU) ? "VRAM —" : "VRAM " + Math.round(r.vramU / 1048576) + " / " + Math.round(r.vramT / 1048576) + " MB"
                       der: r.grados(r.num(sGpuT)) } }
        }
        Tarjeta {
            Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 1; Layout.preferredHeight: 1
            titulo: "Red"; derecha: [ Valor { text: r.sistema.red.tipo === "wifi" ? "Wi-Fi" : r.sistema.red.tipo === "cable" ? "Cable" : "Sin red" } ]
            Column { width: parent.width; spacing: 4
                RowLayout { width: parent.width; height: 18; spacing: 6
                    Text { Layout.fillWidth: true; Layout.preferredWidth: 1; text: r.sistema.red.nombre || "—"; color: T.texto; font.family: T.fuente
                        font.pixelSize: 12; elide: Text.ElideRight }
                    Row { spacing: 2; visible: r.sistema.red.senal !== null && r.sistema.red.senal !== undefined
                        Layout.alignment: Qt.AlignVCenter
                        Repeater { model: 4
                            Rectangle { width: 3; height: 4 + index * 3; radius: 1; y: 9 - index * 3
                                color: (r.sistema.red.senal || 0) > index * 25 ? T.texto : Qt.rgba(1, 1, 1, 0.2) } } }
                    Text { visible: r.sistema.red.senal !== null && r.sistema.red.senal !== undefined
                        text: (r.sistema.red.senal || 0) + " %"; color: T.suave; font.family: T.fuente; font.pixelSize: 11 } }
                Dato { izq: "↓ Bajada"; der: r.velocidad(sBaja) }
                Dato { izq: "↑ Subida"; der: r.velocidad(sSube) } }
        }
        Tarjeta {
            Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 1; Layout.preferredHeight: 1
            titulo: "Disco"; derecha: [ Valor { text: r.pct(r.num(sDiscoP)) } ]
            Column { width: parent.width; spacing: 6
                Item { width: 1; height: 4 }
                Barrita { valor: isNaN(r.num(sDiscoP)) ? 0 : r.num(sDiscoP) / 100 }
                Dato { izq: r.gb(r.num(sDiscoU)) + " de " + r.gb(r.num(sDiscoT)) }
                Dato { izq: "Lect. " + r.velocidad(sLee); der: "Escr. " + r.velocidad(sEscribe) } }
        }
        Tarjeta {
            Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 1; Layout.preferredHeight: 1
            readonly property var b: r.sistema.bateria
            titulo: b.hay ? "Batería" : "Limpieza"
            derecha: [ Valor { visible: !!parent.parent.b && parent.parent.b.hay; text: (parent.parent.b.porcentaje || 0) + " %"; color: T.ok } ]
            Column { width: parent.width; spacing: 6
                readonly property var b: parent.parent.b
                Item { width: 1; height: 4; visible: parent.b.hay }
                Barrita { visible: parent.b.hay; valor: (parent.b.porcentaje || 0) / 100; tono: T.ok }
                Dato { visible: parent.b.hay
                    izq: parent.b.estado === "cargando" ? "Cargando" : parent.b.estado === "descargando" ? "Con batería" : "Llena"
                    der: parent.b.minutos === null || parent.b.minutos === undefined ? ""
                         : (parent.b.estado === "cargando" ? "llena en " : "quedan ") + C.textoIntervalo(parent.b.minutos).replace("cada ", "") }
                Text { visible: !!r.aviso; text: r.aviso; color: T.ok; font.family: T.fuente; font.pixelSize: 11 }
                Flow { width: parent.width; spacing: 6
                    Boton { icono: "escoba"; texto: "Liberar memoria"; onPulsado: r.cima.orden("tinta-limpiar memoria") }
                    Boton { icono: "papelera"; texto: "Borrar caché"; onPulsado: r.cima.orden("tinta-limpiar cache") } }
            }
        }
    }
}

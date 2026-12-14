// Polvo de Tinta: deshace `objetivo` en granos de ceniza que se lleva el viento, igual que las ventanas al cerrarse
// (efecto de KWin «tinta-desintegrar»). Solo se dispara al apagar: `tinta-despedida` escribe "2" en la marca
// cuando las ventanas ya se han cerrado; con cualquier otro valor el widget se ve con normalidad.
import QtQuick
import Qt.labs.folderlistmodel
import "Tema.js" as T

Item {
    id: polvo
    property Item objetivo: null
    property int retraso: 0          // ms antes de empezar (para escalonar varios widgets)
    property int duracion: 1500      // lo mismo que tarda una ventana
    property real sentidoY: 1
    property bool activo: false
    property real progreso: 0
    readonly property string marca: "/run/user/1000/tinta-apagando"

    // se coloca encima del objetivo, como hermano suyo
    onObjetivoChanged: if (objetivo && objetivo.parent) parent = objetivo.parent
    x: objetivo ? objetivo.x : 0; y: objetivo ? objetivo.y : 0
    width: objetivo ? objetivo.width : 0; height: objetivo ? objetivo.height : 0
    z: 10000
    visible: activo

    function leer() {
        var x = new XMLHttpRequest()
        x.onreadystatechange = function () {
            if (x.readyState === XMLHttpRequest.DONE) polvo.activo = (x.responseText || "").trim() === "2"
        }
        try { x.open("GET", "file://" + polvo.marca); x.send() } catch (e) {}
    }
    // Sin marca no hay nada que leer: se vigila la carpeta (inotify, sin despertar a plasmashell) y solo mientras
    // la marca existe se lee su contenido al ritmo de antes.
    FolderListModel { id: vigia; folder: "file:///run/user/1000"; nameFilters: ["tinta-apagando"]; showDirs: false
        onCountChanged: if (count > 0) polvo.leer(); else polvo.activo = false }
    Timer { interval: T.portatil ? 600 : 250; running: vigia.count > 0; repeat: true; onTriggered: polvo.leer() }

    onActivoChanged: {
        if (activo) deshacer.restart()
        else { deshacer.stop(); progreso = 0 }
    }
    SequentialAnimation {
        id: deshacer
        PauseAnimation { duration: polvo.retraso }
        NumberAnimation { target: polvo; property: "progreso"; from: 0; to: 1.12; duration: polvo.duracion }
    }

    ShaderEffectSource {
        id: textura
        sourceItem: polvo.activo ? polvo.objetivo : null
        hideSource: polvo.activo
        visible: false
    }
    ShaderEffect {
        anchors.fill: parent
        property var fuente: textura
        property real progreso: polvo.progreso
        property size tam: Qt.size(width, height)
        property real sentidoY: polvo.sentidoY
        fragmentShader: Qt.resolvedUrl("polvo.frag.qsb")
    }
}

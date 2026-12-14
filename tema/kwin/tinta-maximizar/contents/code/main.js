// Maximizar = ocupar la pantalla menos la columna izquierda (minimizadas), sin dejar de estar maximizada:
// así KWin pone el botón de restaurar y Rounded Corners quita el redondeo (las esquinas encajan con la pantalla).
const IZQ = 189;          // ancho reservado a la izquierda (medido sobre Firefox)

function zona(w) {
    const a = workspace.clientArea(KWin.MaximizeArea, w);
    return { x: a.x + IZQ, y: a.y, width: a.width - IZQ, height: a.height };
}
function copia(g) { return { x: g.x, y: g.y, width: g.width, height: g.height }; }
function igual(g, z) {
    return Math.abs(g.x - z.x) < 2 && Math.abs(g.y - z.y) < 2 &&
           Math.abs(g.width - z.width) < 2 && Math.abs(g.height - z.height) < 2;
}

function vigilar(w) {
    if (!w.normalWindow) return;
    let previa = null;            // tamaño de antes de maximizar, para restaurarlo
    function ajustar() {
        if (w.maximizeMode !== 3 || w.fullScreen) return;
        const z = zona(w);
        if (!igual(w.frameGeometry, z)) w.frameGeometry = z;
    }
    w.maximizedAboutToChange.connect(modo => {
        if (modo === 3 && w.maximizeMode !== 3) previa = copia(w.frameGeometry);
    });
    w.maximizedChanged.connect(() => {
        if (w.maximizeMode === 3) ajustar();
        else if (w.maximizeMode === 0 && previa) { w.frameGeometry = previa; previa = null; }
    });
    w.frameGeometryChanged.connect(ajustar);   // KWin la vuelve a estirar a toda la pantalla
    // Pantalla completa (vídeos, juegos…): toda la pantalla, sin respetar la columna; al salir, vuelve a su zona.
    w.fullScreenChanged.connect(() => {
        if (w.fullScreen) w.frameGeometry = workspace.clientArea(KWin.FullScreenArea, w);
        else ajustar();
    });
    ajustar();
}

workspace.windowList().forEach(vigilar);
workspace.windowAdded.connect(vigilar);

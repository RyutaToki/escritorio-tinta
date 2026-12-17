// Maximizar = ocupar la pantalla menos la columna izquierda (minimizadas, si está activada), sin dejar de estar maximizada:
// así KWin pone el botón de restaurar y Rounded Corners quita el redondeo (las esquinas encajan con la pantalla).
// Además, cuando se abre el panel de avisos (org.tinta.avisos) las ventanas que quedarían debajo se deslizan a la
// izquierda para dejarle hueco, y vuelven a su sitio al cerrarlo. Este script es el único que mueve ventanas,
// para que el ajuste de las maximizadas y el desplazamiento no se peleen.
const IZQ = 189;          // ancho reservado a la izquierda (medido sobre Firefox)
// Con la columna de minimizadas desactivada (Windows+X en tinta-minimizadas) no hay nada que respetar: maximizar
// ocupa todo el ancho. tinta-minimizadas avisa invocando estos dos atajos sin tecla.
let libre = false;
function reajustarTodas() { workspace.windowList().forEach(w => { if (w.normalWindow) ajustarMax(w); }); }
registerShortcut("Tinta maximizar: todo el ancho", "Maximizar sin dejar hueco a la columna de minimizadas", "",
                 () => { libre = true; reajustarTodas(); });
registerShortcut("Tinta maximizar: respetar la columna", "Maximizar dejando hueco a la columna de minimizadas", "",
                 () => { libre = false; reajustarTodas(); });
const AVISOS = 380 + 2 * 14;   // tarjeta de avisos + su separación a cada lado (copiado de org.tinta.avisos)
const DURACION = 260;     // como la tarjeta de avisos al entrar (OutCubic)

// ── Hueco para los avisos ──
let avance = 0;           // 0 = sin hueco, 1 = hueco completo; se anima entre los dos
let desde = 0, hacia = 0, inicio = 0;
let pantallaAvisos = null;            // pantalla en la que está el panel
const deseo = new Map();              // ventana → píxeles que debe apartarse con el hueco completo (no maximizadas)
const apartado = new Map();           // ventana → píxeles que se ha apartado ya

function enEsteEscritorio(w) {
    return w.onAllDesktops || w.desktops.some(d => d.id === workspace.currentDesktop.id);
}
function esPanel(w) { return w.caption.indexOf("tinta-avisos") === 0; }
function movible(w) {
    return w.normalWindow && !w.minimized && !w.fullScreen && !w.deleted && !esPanel(w) &&
           w.caption !== "tinta-minimizadas" && enEsteEscritorio(w) &&
           (!pantallaAvisos || w.output === pantallaAvisos);
}
function maximizada(w) { return w.maximizeMode === 3 && !w.fullScreen; }

function suave(t) { return 1 - Math.pow(1 - t, 3); }   // OutCubic

const reloj = new QTimer();
reloj.interval = 16;
reloj.timeout.connect(() => {
    const t = Math.min(1, (Date.now() - inicio) / DURACION);
    avance = desde + (hacia - desde) * suave(t);
    aplicar();
    if (t >= 1) {
        reloj.stop();
        if (hacia === 0) { deseo.clear(); apartado.clear(); }
    }
});

function aplicar() {
    deseo.forEach((px, w) => {
        if (w.deleted) return;
        const quiero = Math.round(px * avance);
        const ya = apartado.get(w) || 0;
        if (quiero === ya) return;
        apartado.set(w, quiero);
        if (maximizada(w)) { w.frameGeometry = zona(w); return; }   // exacta: igual() toleraría el último píxel
        const g = w.frameGeometry;
        w.frameGeometry = { x: g.x - (quiero - ya), y: g.y, width: g.width, height: g.height };
    });
}

function hueco(abierto, panel) {
    if (abierto === (hacia === 1)) return;
    if (abierto && avance === 0) {      // si se reabre a mitad de cerrar, se reutiliza lo calculado
        pantallaAvisos = panel ? panel.output : null;
        deseo.clear();
        workspace.windowList().forEach(w => {
            if (!movible(w)) return;
            if (maximizada(w)) { deseo.set(w, AVISOS); return; }
            const a = workspace.clientArea(KWin.MaximizeArea, w);
            const g = w.frameGeometry;
            const sobra = g.x + g.width - (a.x + a.width - AVISOS);   // lo que se mete bajo el panel
            if (sobra > 0) deseo.set(w, sobra);
        });
    }
    desde = avance; hacia = abierto ? 1 : 0; inicio = Date.now();
    reloj.start();
}

function vigilarPanel(w) {
    function mirar() { if (esPanel(w)) hueco(w.caption.indexOf("abierto") > 0, w); }
    w.captionChanged.connect(mirar);
    mirar();
}

// ── Maximizar a la zona ──
function zona(w) {
    const a = workspace.clientArea(KWin.MaximizeArea, w);
    const d = deseo.has(w) ? (apartado.get(w) || 0) : 0;
    const izq = libre ? 0 : IZQ;
    return { x: a.x + izq - d, y: a.y, width: a.width - izq, height: a.height };
}
function copia(g) { return { x: g.x, y: g.y, width: g.width, height: g.height }; }
function igual(g, z) {
    return Math.abs(g.x - z.x) < 2 && Math.abs(g.y - z.y) < 2 &&
           Math.abs(g.width - z.width) < 2 && Math.abs(g.height - z.height) < 2;
}
function ajustarMax(w) {
    if (w.maximizeMode !== 3 || w.fullScreen) return;
    const z = zona(w);
    if (!igual(w.frameGeometry, z)) w.frameGeometry = z;
}

// ── Anillo (menú de inicio, org.tinta.anillo) ──
// Ocupa toda la pantalla (su desenfoque también va detrás del Riel), pero como ventana normal y no a pantalla
// completa: así el Riel, que mientras el Anillo está abierto se queda a la vista, se dibuja por encima.
function esAnillo(w) { return w.caption.indexOf("tinta-anillo") === 0; }
function ajustarAnillo(w) {
    const z = workspace.clientArea(KWin.FullScreenArea, w);
    if (w.fullScreen) w.fullScreen = false;
    if (w.keepAbove) w.keepAbove = false;
    if (!igual(w.frameGeometry, z)) w.frameGeometry = z;
}

function vigilar(w) {
    vigilarPanel(w);
    if (esAnillo(w)) {
        w.frameGeometryChanged.connect(() => ajustarAnillo(w));
        w.fullScreenChanged.connect(() => ajustarAnillo(w));
        ajustarAnillo(w);
        return;
    }
    if (!w.normalWindow) return;
    let previa = null;            // tamaño de antes de maximizar, para restaurarlo
    const ajustar = () => ajustarMax(w);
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
workspace.windowRemoved.connect(w => {
    if (esPanel(w)) hueco(false, null);
    deseo.delete(w); apartado.delete(w);
});

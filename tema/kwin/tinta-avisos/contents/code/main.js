// Tinta · el panel de avisos (org.tinta.avisos) y sus emergentes entran deslizándose desde el borde derecho
// y salen por el mismo sitio. Plasma no anima sus ventanas flotantes, así que sin esto aparecían de golpe.
// Se reconocen por el título: «tinta-avisos[ · abierto]» (el panel) y «tinta-emergente» (cada notificación).
"use strict";

class Avisos {
    constructor() {
        effects.windowAdded.connect(this.entra.bind(this));
        effects.windowClosed.connect(this.sale.bind(this));
    }
    static tipo(w) {
        if (w.windowClass.indexOf("plasmashell") < 0) return null;
        if (w.caption.indexOf("tinta-avisos") === 0) return "panel";
        if (w.caption.indexOf("tinta-emergente") === 0) return "emergente";
        return null;
    }
    // Distancia hasta quedar fuera por la derecha de su pantalla (+ un poco para la sombra)
    static fuera(w) {
        const s = w.screen ? w.screen.geometry : null;
        const g = w.geometry;
        return s ? s.x + s.width - g.x + 24 : g.width + 40;
    }
    entra(w) {
        const t = Avisos.tipo(w);
        if (!t || effects.hasActiveFullScreenEffect) return;
        w.setData(Effect.WindowAddedGrabRole, effect);     // que no la anime otro efecto
        // El desenfoque se salta las ventanas transformadas (desplazadas): sin esto la tarjeta
        // se deslizaba transparente y el cristal aparecía de golpe al terminar.
        w.setData(Effect.WindowForceBlurRole, true);
        if (w.tintaSale) { cancel(w.tintaSale); delete w.tintaSale; }
        w.tintaEntra = animate({ window: w, curve: QEasingCurve.OutCubic, duration: animationTime(t === "panel" ? 280 : 240),
            // Sin fundido: con él la tarjeta entraba transparente (el cristal y el texto «cargaban» después).
            animations: [{ type: Effect.Translation, from: { value1: Avisos.fuera(w), value2: 0 }, to: { value1: 0, value2: 0 } }] });
    }
    sale(w) {
        const t = Avisos.tipo(w);
        if (!t || effects.hasActiveFullScreenEffect || !w.visible) return;
        if (effect.isGrabbed(w, Effect.WindowClosedGrabRole)) return;
        if (w.tintaEntra) { cancel(w.tintaEntra); delete w.tintaEntra; }
        w.setData(Effect.WindowClosedGrabRole, effect);
        w.setData(Effect.WindowForceBlurRole, true);
        w.tintaSale = animate({ window: w, curve: QEasingCurve.InCubic, duration: animationTime(t === "panel" ? 220 : 200),
            animations: [{ type: Effect.Translation, from: { value1: 0, value2: 0 }, to: { value1: Avisos.fuera(w), value2: 0 } },
                         { type: Effect.Opacity, curve: QEasingCurve.InQuad, from: 1, to: 0 }] });
    }
}
new Avisos();

// Tinta · minimizar al lateral: como la lámpara mágica, pero hacia el borde izquierdo, al hueco exacto
// donde el script tinta-minimizadas pondrá la miniatura de la ventana. Al restaurar, sale de ese mismo hueco.
// La colocación de las tarjetas copia la de tinta-minimizadas/contents/ui/main.qml: si cambias una, cambia la otra.
"use strict";

// Todas las tarjetas de 240×170 (ver medidas() en tinta-minimizadas).
const TARJETA = { ancho: 240, altoMin: 170, altoMax: 170, separacion: 24, margen: 14, maximo: 40, relleno: 20,
                  arriba: 16, abajo: 16 };

class Minimizar {
    constructor() {
        this.shader = effect.addFragmentShader(Effect.MapTexture, "minimizar.frag");
        this.cuando = new Map();   // ventana → momento en que se minimizó (EffectWindow no tiene internalId)
        this.orden = 0;
        effect.configChanged.connect(this.leer.bind(this));
        effects.windowAdded.connect(this.vigilar.bind(this));
        effects.windowClosed.connect((w) => this.cuando.delete(w));
        for (const w of effects.stackingOrder) {
            this.vigilar(w);
            if (w.minimized) this.cuando.set(w, ++this.orden);   // mismo criterio que el script al arrancar
        }
        this.leer();
    }
    leer() { this.duracion = animationTime(effect.readConfig("Duracion", 480)); }

    vigilar(w) {
        w.minimizedChanged.connect(() => {
            if (w.minimized) { this.cuando.set(w, Date.now() + 1e12); this.animar(w, true); }
            else this.animar(w, false);
        });
    }

    static cuenta(w) {   // las mismas ventanas que enseña la franja
        return w.normalWindow && !(w.skipTaskbar || w.skipsTaskbar) && w.onCurrentDesktop && w.onCurrentActivity;
    }
    medidas(w) {
        const g = w.geometry, p = g.width > 0 ? g.height / g.width : 0.62;
        return { w: TARJETA.ancho, h: Math.round(Math.max(TARJETA.altoMin, Math.min(TARJETA.altoMax, TARJETA.ancho * p))) };
    }

    // Rectángulo (global) de la tarjeta de «w» en la franja, contando con que «w» está minimizada.
    hueco(w) {
        const lista = effects.stackingOrder.filter((v) => v !== w && v.minimized && Minimizar.cuenta(v));
        lista.push(w);
        const t = (v) => this.cuando.get(v) || 0;
        lista.sort((a, b) => t(b) - t(a));
        const area = effects.activeScreen.geometry;
        const zonaY = area.y + TARJETA.arriba, zonaAlto = area.height - TARJETA.arriba - TARJETA.abajo;
        const vistas = lista.slice(0, TARJETA.maximo);
        const i = vistas.indexOf(w);
        if (i < 0) return null;   // no le toca sitio en la franja
        const medidas = vistas.map((v) => this.medidas(v)), altos = medidas.map((m) => m.h);
        const total = altos.reduce((s, h) => s + h, 0) + TARJETA.separacion * (altos.length - 1);
        // La franja se centra en la zona si cabe; si no, ocupa toda la zona y la lista se desplaza
        // (al minimizar vuelve arriba; al restaurar una de más abajo no sabemos el desplazamiento: se acota a la zona).
        const alto = Math.min(total + 2 * TARJETA.relleno, zonaAlto);
        let y = zonaY + Math.round((zonaAlto - alto) / 2) + TARJETA.relleno;
        for (let k = 0; k < i; k++) y += altos[k] + TARJETA.separacion;
        y = Math.max(zonaY, Math.min(zonaY + zonaAlto - altos[i], y));
        return { x: area.x + TARJETA.margen, y: y, width: medidas[i].w, height: altos[i] };
    }

    animar(w, minimizando) {
        if (effects.hasActiveFullScreenEffect || !Minimizar.cuenta(w)) return;
        for (const a of ["tintaMin", "tintaRest"]) if (w[a]) { cancel(w[a]); delete w[a]; }
        const g = w.geometry, h = this.hueco(w);
        if (!h) return;
        const desp = { value1: h.x - g.x - (g.width - h.width) / 2, value2: h.y - g.y - (g.height - h.height) / 2 };
        const cero = { value1: 0, value2: 0 };
        const grande = { value1: g.width, value2: g.height }, chica = { value1: h.width, value2: h.height };
        // Dónde cae el hueco en vertical, relativo a la ventana: hacia ahí se estrecha el lado izquierdo.
        const destinoY = Math.max(0.1, Math.min(0.9, (h.y + h.height / 2 - g.y) / Math.max(1, g.height)));
        const anim = {
            window: w, duration: this.duracion, keepAlive: false,
            curve: minimizando ? QEasingCurve.InOutCubic : QEasingCurve.OutCubic,
            animations: [
                { type: Effect.Size, from: minimizando ? grande : chica, to: minimizando ? chica : grande },
                { type: Effect.Translation, from: minimizando ? cero : desp, to: minimizando ? desp : cero },
                { type: Effect.ShaderUniform, fragmentShader: this.shader, uniform: "uProgreso",
                  from: minimizando ? 0.0 : 1.0, to: minimizando ? 1.0 : 0.0, curve: QEasingCurve.Linear },
                { type: Effect.ShaderUniform, fragmentShader: this.shader, uniform: "uDestino", from: destinoY, to: destinoY },
                // Better Blur desenfoca con la opacidad de la ventana: bajándola pronto, el cristal de detrás
                // no se queda como un recuadro donde estaba la ventana. El shader no usa esta opacidad
                // (hace su propio fundido al final, cuando la tarjeta aparece debajo).
                { type: Effect.Opacity, from: minimizando ? 1.0 : 0.0, to: minimizando ? 0.0 : 1.0,
                  curve: minimizando ? QEasingCurve.OutCubic : QEasingCurve.InCubic }
            ]
        };
        if (minimizando) w.tintaMin = animate(anim); else w.tintaRest = animate(anim);
    }
}
new Minimizar();

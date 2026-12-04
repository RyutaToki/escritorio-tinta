// Tinta · al abrir, zoom suave como «Escalar»; al cerrar, la ventana se deshace en polvo (el chasquido).
"use strict";

const fuera = { "ksmserver ksmserver": 1, "ksmserver-logout-greeter ksmserver-logout-greeter": 1, "ksplashqml ksplashqml": 1 };

class Desintegrar {
    constructor() {
        this.shader = effect.addFragmentShader(Effect.MapTexture, "desintegrar.frag");
        effect.configChanged.connect(this.leer.bind(this));
        effect.animationEnded.connect(this.limpiar.bind(this));
        effects.windowAdded.connect(this.abierta.bind(this));
        effects.windowClosed.connect(this.cerrada.bind(this));
        this.leer();
    }
    leer() {
        this.dEntrar = animationTime(effect.readConfig("DuracionEntrar", 200));
        this.dSalir = animationTime(effect.readConfig("DuracionSalir", 1500));
    }
    static animable(w) {
        if (w.windowClass == "plasmashell plasmashell" || w.windowClass == "plasmashell org.kde.plasmashell") return w.hasDecoration;
        if (fuera[w.windowClass] || w.windowClass.indexOf("tinta-cursor") >= 0) return false; // capa del cursor al apagar
        if (w.windowClass.indexOf("spectacle") >= 0 && !w.hasDecoration) return false;
        if (w.popupWindow || w.lockScreen || w.outline || !w.managed) return false;
        return w.hasDecoration || w.normalWindow || w.dialog;
    }
    forzar(w, si) {
        w.setData(Effect.WindowForceBackgroundContrastRole, si ? true : null);
        w.setData(Effect.WindowForceBlurRole, si ? true : null);
    }
    limpiar(w) { this.forzar(w, false); }
    abierta(w) {
        if (effects.hasActiveFullScreenEffect || !Desintegrar.animable(w) || !w.visible) return;
        if (effect.isGrabbed(w, Effect.WindowAddedGrabRole)) return;
        this.forzar(w, true);
        w.tintaEntrada = animate({ window: w, curve: QEasingCurve.OutCubic, duration: this.dEntrar,
            animations: [{ type: Effect.Scale, from: 0.86 }, { type: Effect.Opacity, from: 0 }] });
    }
    cerrada(w) {
        if (effects.hasActiveFullScreenEffect || !Desintegrar.animable(w)) return;
        if (!w.visible || w.skipsCloseAnimation || effect.isGrabbed(w, Effect.WindowClosedGrabRole)) return;
        if (w.tintaEntrada) { cancel(w.tintaEntrada); delete w.tintaEntrada; }
        w.setData(Effect.WindowClosedGrabRole, effect);
        w.tintaSalida = animate({ window: w, duration: this.dSalir,
            animations: [{ type: Effect.ShaderUniform, uniform: "uProgreso", from: 0.0, to: 1.0, fragmentShader: this.shader },
                         // Better Blur desenfoca con la opacidad de la ventana: bajándola, el cristal de detrás se apaga
                         // a la vez que la ventana se deshace (si no, quedaba un recuadro de desenfoque hasta el final).
                         // El shader no usa esta opacidad, así que los granos no se desvanecen antes de tiempo.
                         { type: Effect.Opacity, curve: QEasingCurve.InOutSine, to: 0.0 }] });
    }
}
new Desintegrar();

#version 300 es
// Tinta · minimizar al lateral: el lado izquierdo de la ventana se estrecha hacia el hueco de su miniatura
// (como la lámpara mágica, pero de lado). El estrechamiento sube y baja: al llegar, la ventana ya es una tarjeta.
precision highp float;
uniform sampler2D sampler;
uniform vec4 modulation;
uniform float saturation;
uniform float uProgreso;   // 0 → 1 mientras se minimiza
uniform float uDestino;    // altura (0 arriba, 1 abajo) del hueco, relativa a la ventana
in vec2 texcoord0;
out vec4 fragColor;

void main() {
    float t = clamp(uProgreso, 0.0, 1.0);
    float u = texcoord0.x, v = texcoord0.y;
    // cuánto se estrecha: nada al principio ni al final, mucho a mitad de camino
    float a = pow(sin(3.14159265 * t), 0.9) * 0.82;
    float peso = pow(1.0 - u, 1.7);                      // la izquierda (hacia la franja) se estrecha más
    float medio = max(0.06, 1.0 - a * peso);             // fracción de alto que queda en esta columna
    float centro = mix(0.5, clamp(uDestino, 0.0, 1.0), a * peso);
    float vs = (v - centro) / medio + 0.5;
    if (vs < 0.0 || vs > 1.0) { fragColor = vec4(0.0); return; }
    vec4 c = texture(sampler, vec2(u, vs));
    // borde suave del embudo
    float px = 1.5 / (float(textureSize(sampler, 0).y) * medio);
    c *= smoothstep(0.0, px, vs) * smoothstep(0.0, px, 1.0 - vs);
    if (saturation != 1.0) {
        float l = dot(c.rgb, vec3(0.2126, 0.7152, 0.0722));
        c.rgb = mix(vec3(l), c.rgb, saturation);
    }
    // Sin «modulation.a»: el efecto baja la opacidad solo para apagar el desenfoque de detrás (Better Blur).
    fragColor = c * (1.0 - smoothstep(0.82, 1.0, t));
}

#version 300 es
// Tinta · desintegración: la ventana se rompe en granos que el viento arrastra y convierte en ceniza.
// Cada fragmento busca hacia atrás, en la dirección del viento, qué grano ha llegado hasta él.
precision highp float;
uniform sampler2D sampler;
uniform vec4 modulation;
uniform float saturation;
uniform float uProgreso;
in vec2 texcoord0;
out vec4 fragColor;

const float GRANO = 4.0;      // px
const float RECORRIDO = 170.0; // px que viaja un grano como mucho
const float PASO = 2.5;
const vec3 CENIZA = vec3(0.23, 0.20, 0.18);

float azar(vec2 c) { return fract(sin(dot(c, vec2(12.9898, 78.233))) * 43758.5453); }
float ruido(vec2 p) {
    vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
    return mix(mix(azar(i), azar(i + vec2(1, 0)), f.x), mix(azar(i + vec2(0, 1)), azar(i + vec2(1, 1)), f.x), f.y);
}

void main() {
    vec2 tam = vec2(textureSize(sampler, 0));
    vec2 p = texcoord0 * tam;
    vec2 viento = normalize(vec2(1.0, -0.55));
    float t = uProgreso;
    vec4 color = vec4(0.0);
    for (float s = 0.0; s <= RECORRIDO; s += PASO) {
        vec2 q = p - viento * s;
        if (q.x < 0.0 || q.y < 0.0 || q.x > tam.x || q.y > tam.y) break;
        vec2 celda = floor(q / GRANO);
        vec2 uv = celda * GRANO / tam;
        float r = azar(celda);
        // frente que barre de un lado a otro, deshilachado con ruido; cada grano empieza en su momento
        float frente = 1.0 - uv.x * 0.55 - (1.0 - uv.y) * 0.15 + (ruido(uv * 7.0) - 0.5) * 0.35;
        float inicio = clamp(frente, 0.0, 1.0) * 0.62 + r * 0.12;
        float vida = clamp((t - inicio) / 0.32, 0.0, 1.0);
        if (vida <= 0.0) {
            if (s < PASO) {
                // el frente que se acerca ya va volviendo la ventana ceniza
                vec4 c = texture(sampler, texcoord0);
                float aviso = smoothstep(inicio - 0.10, inicio, t) * 0.55;
                color = vec4(mix(c.rgb, CENIZA * c.a, aviso), c.a);
                break;
            }
            continue;
        }
        float m = vida * vida * RECORRIDO * (0.35 + 0.65 * r);
        float lado = GRANO * 0.5 * (1.0 - 0.55 * vida);
        vec2 centro = (celda + 0.5) * GRANO + viento * m + vec2(-viento.y, viento.x) * sin(vida * 6.0 + r * 6.28) * 3.0 * vida;
        vec2 d = abs(p - centro);
        if (max(d.x, d.y) < lado) {
            vec4 c = texture(sampler, ((celda + 0.5) * GRANO) / tam);
            float a = c.a * pow(1.0 - vida, 1.3);
            vec3 rgb = mix(c.rgb / max(c.a, 0.001), CENIZA, smoothstep(0.0, 0.4, vida) * 0.92);
            color = vec4(rgb * a, a);
            break;
        }
    }
    // Sin «modulation»: el efecto anima la opacidad a 0 solo para apagar el desenfoque de detrás (Better Blur).
    fragColor = color;
}

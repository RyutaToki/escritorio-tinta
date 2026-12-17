// Pruebas de la lógica del aviso en el anillo (tema/osd/org/kde/plasma/workspace/osd/Osd.js).
import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";

const cargar = (ruta, nombres) => new Function(readFileSync(new URL(ruta, import.meta.url), "utf8")
  .replace(/^\.pragma library.*$/m, "") + `\nreturn { ${nombres} };`)();
const O = cargar("../tema/osd/org/kde/plasma/workspace/osd/Osd.js", "fraccion, etiqueta, texto, sitio");

test("fraccion: valor entre 0 y 1, con sobreamplificación recortada", () => {
  assert.equal(O.fraccion(40, 100), 0.4);
  assert.equal(O.fraccion(0, 100), 0);
  assert.equal(O.fraccion(150, 100), 1);
  assert.equal(O.fraccion(120, 150), 0.8);
  assert.equal(O.fraccion(-5, 100), 0);
  assert.equal(O.fraccion(50, 0), 0);          // máximo raro: sin arco
  assert.equal(O.fraccion(undefined, 100), 0);
});

test("etiqueta: qué es, por el icono", () => {
  assert.equal(O.etiqueta("audio-volume-medium"), "VOLUMEN");
  assert.equal(O.etiqueta("audio-volume-muted"), "SILENCIO");
  assert.equal(O.etiqueta("microphone-sensitivity-high"), "MICRÓFONO");
  assert.equal(O.etiqueta("microphone-sensitivity-muted"), "MICRO SILENCIADO");
  assert.equal(O.etiqueta("display-brightness-symbolic"), "BRILLO");
  assert.equal(O.etiqueta("video-display-brightness"), "BRILLO");
  assert.equal(O.etiqueta("input-keyboard-brightness"), "TECLADO");
  assert.equal(O.etiqueta("keyboard-brightness-symbolic"), "TECLADO");
  assert.equal(O.etiqueta("input-keyboard"), "");
  assert.equal(O.etiqueta(""), "");
  assert.equal(O.etiqueta(undefined), "");
});

test("texto: número redondeado con valor; si no, el texto de Plasma", () => {
  assert.equal(O.texto(40, true, ""), "40");
  assert.equal(O.texto(39.6, true, ""), "40");
  assert.equal(O.texto(120, true, ""), "120");
  assert.equal(O.texto("Español", false, ""), "Español");
  assert.equal(O.texto(undefined, false, "Micrófono silenciado"), "Micrófono silenciado");
  assert.equal(O.texto(undefined, true, ""), "0");
});

test("sitio: bajo el tiempo del reloj, centrada con su hora y dentro de la pantalla", () => {
  assert.deepEqual(O.sitio(1920, 1080, 278, 74), { x: 1587, y: 756 });
  for (const [w, h] of [[1920, 1080], [2560, 1440], [1366, 768], [1080, 1920]]) {
    const p = O.sitio(w, h, 300, 80);
    assert.ok(p.x >= 16 && p.x + 300 <= w - 16, `x dentro en ${w}x${h}`);
    assert.ok(p.y + 80 <= h - 16, `y dentro en ${w}x${h}`);
    assert.ok(p.y >= 0.69 * h, `bajo el tiempo del reloj en ${w}x${h}`);
  }
});

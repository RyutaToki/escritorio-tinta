// Pruebas de la lógica del aviso en el anillo (tema/osd/org/kde/plasma/workspace/osd/Osd.js).
import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";

const cargar = (ruta, nombres) => new Function(readFileSync(new URL(ruta, import.meta.url), "utf8")
  .replace(/^\.pragma library.*$/m, "") + `\nreturn { ${nombres} };`)();
const O = cargar("../tema/osd/org/kde/plasma/workspace/osd/Osd.js", "fraccion, etiqueta, texto, medidas, angulo");
const R = cargar("../plasmoides/org.tinta.reloj/contents/ui/Reloj.js", "medidas, angulo");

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

test("medidas y ángulo: el mismo anillo que el reloj lateral", () => {
  for (const alto of [1080, 1440, 768]) {
    const ancho = Math.ceil(0.42 * alto);
    assert.deepEqual(O.medidas(ancho, alto), R.medidas(ancho, alto));
  }
  for (const fr of [0, 0.25, 0.5, 1]) assert.equal(O.angulo(fr), R.angulo(fr));
});

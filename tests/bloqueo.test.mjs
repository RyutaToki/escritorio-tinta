// Pruebas de la lógica del anillo de la pantalla de bloqueo (tema/bloqueo/Bloqueo.js).
import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";

const B = new Function(readFileSync(new URL("../tema/bloqueo/Bloqueo.js", import.meta.url), "utf8")
  .replace(/^\.pragma library.*$/m, "") + "\nreturn { fraccion, encendida, angulo, medidas, hora, fecha };")();
const cerca = (a, b) => assert.ok(Math.abs(a - b) < 1e-9, `${a} ≠ ${b}`);

test("fraccion: vuelta completa de 12 horas", () => {
  assert.equal(B.fraccion(0, 0), 0);
  assert.equal(B.fraccion(12, 0), 0);
  assert.equal(B.fraccion(3, 0), 0.25);
  assert.equal(B.fraccion(18, 30), 6.5 / 12);
});

test("encendida: las marcas de las horas pasadas", () => {
  assert.ok(B.encendida(0, 0));
  assert.ok(B.encendida(3, 0.25));
  assert.ok(!B.encendida(4, 0.25));
  assert.ok(B.encendida(11, 11.5 / 12));
});

test("angulo: las 12 arriba y en sentido horario", () => {
  cerca(B.angulo(0), -Math.PI / 2);
  cerca(B.angulo(0.25), 0);            // las 3, a la derecha
  cerca(B.angulo(0.5), Math.PI / 2);   // las 6, abajo
});

test("medidas: anillo centrado que cabe en cualquier pantalla", () => {
  const m = B.medidas(1920, 1080);
  assert.equal(m.cx, 960); assert.equal(m.cy, 540);
  cerca(m.radio, 0.31 * 1080);
  const vertical = B.medidas(1080, 1920);          // pantalla girada: manda el lado corto
  assert.ok(2 * vertical.radio < 1080);
});

test("hora: dos cifras, 24 h", () => {
  assert.deepEqual(B.hora(new Date(2026, 11, 17, 2, 5)), { hh: "02", mm: "05" });
  assert.deepEqual(B.hora(new Date(2026, 11, 17, 23, 59)), { hh: "23", mm: "59" });
});

test("fecha: en español aunque el bloqueo no tenga el idioma", () => {
  assert.equal(B.fecha(new Date(2026, 11, 17)), "JUE · 17 DIC");
  assert.equal(B.fecha(new Date(2027, 0, 3)), "DOM · 3 ENE");
});

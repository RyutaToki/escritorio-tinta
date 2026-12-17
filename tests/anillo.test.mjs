// Pruebas de la geometría del menú Anillo (plasmoides/org.tinta.anillo/contents/ui/Anillo.js).
import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";

const src = readFileSync(new URL("../plasmoides/org.tinta.anillo/contents/ui/Anillo.js", import.meta.url), "utf8")
  .replace(/^\.pragma library.*$/m, "");
const A = new Function(src + "\nreturn { medidas, anguloReloj, puesto, mover, rodar, ciclo, fraccion12, encendida, posHora, puntoReloj, fechaReloj, horaReloj };")();
const cerca = (a, b, tol = 1) => assert.ok(Math.abs(a - b) <= tol, `${a} no está cerca de ${b}`);
const m = A.medidas(1920, 1080);

test("medidas: el mismo anillo que el reloj lateral", () => {
  assert.equal(m.cx, 1920); assert.equal(m.cy, 540); cerca(m.radio, 406.3); cerca(m.radioApps, 500);   // centro en el borde
  cerca(A.anguloReloj(0) * 180 / Math.PI, -90, 1e-9); cerca(A.anguloReloj(1) * 180 / Math.PI, -270, 1e-9);
});

test("puesto: la elegida a las 9, más fuera y más grande", () => {
  const p = A.puesto(0, 0, 0, m);
  assert.equal(p.grados, 180); cerca(p.x, m.cx - (m.radioApps + 20)); cerca(p.y, m.cy, 1e-6);
  assert.equal(p.escala, 1.18); assert.equal(p.opacidad, 1);
});

test("puesto: separación de 19° y desvanecido en los extremos", () => {
  assert.equal(A.puesto(1, 0, 0, m).grados, 161);
  assert.equal(A.puesto(4, 0, 0, m).opacidad, 0.35);
  assert.equal(A.puesto(5, 0, 0, m).opacidad, 0);
  assert.ok(A.puesto(-3, 0, 0, m).y < m.cy);
  assert.ok(A.puesto(1, 0, 0, m).y > m.cy);
  assert.ok(A.puesto(3, 3, 0, m).grados === 180);   // girar lleva otra app a las 9
});

test("mover: sin salirse de la lista", () => {
  assert.equal(A.mover(0, 10, -1), 0); assert.equal(A.mover(9, 10, 1), 9);
  assert.equal(A.mover(3, 0, 1), 0); assert.equal(A.mover(3, 10, 1), 4);
});

test("rodar: un paso cada 120 de rueda (touchpad acumula)", () => {
  assert.deepEqual(A.rodar(0, -60), { acumulado: -60, pasos: 0 });
  assert.deepEqual(A.rodar(-60, -60), { acumulado: 0, pasos: 1 });
  assert.deepEqual(A.rodar(0, 240), { acumulado: 0, pasos: -2 });
});

test("ciclo: las categorías dan la vuelta", () => {
  assert.equal(A.ciclo(0, 6, -1), 5); assert.equal(A.ciclo(5, 6, 1), 0); assert.equal(A.ciclo(2, 0, 1), 0);
});

test("reloj en el anillo: marcas encendidas, punto de la hora y fecha (como org.tinta.reloj)", () => {
  assert.equal(A.encendida(0, 0), true); assert.equal(A.encendida(3, 0.25), true); assert.equal(A.encendida(4, 0.25), false);
  assert.equal(A.fraccion12(15, 0), 0.25); assert.equal(A.fraccion12(0, 30), 1 / 24);
  assert.equal(A.posHora(0, 0), 0); assert.equal(A.posHora(11, 0), 1); assert.equal(A.posHora(11, 59), 1);
  assert.equal(A.posHora(17, 30), 5.5 / 11);
  // en grados de pantalla: 0 = arriba (−90°), 1 = abajo (−270° = 90°), por el lado izquierdo
  const p = A.puntoReloj(0.5, { cx: 100, cy: 100, radio: 10 });
  assert.ok(Math.abs(p.x - 90) < 1e-9 && Math.abs(p.y - 100) < 1e-9);
  assert.equal(A.fechaReloj(new Date(2026, 11, 16)), "MIÉ · 16 DIC");
  assert.deepEqual(A.horaReloj(new Date(2026, 11, 16, 7, 5)), { hh: "07", mm: "05" });
});

// Pruebas de la lógica del reloj lateral (plasmoides/org.tinta.reloj/contents/ui/Reloj.js).
import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";

const src = readFileSync(new URL("../plasmoides/org.tinta.reloj/contents/ui/Reloj.js", import.meta.url), "utf8")
  .replace(/^\.pragma library.*$/m, "");
const R = new Function(src + "\nreturn { fraccion12, encendida, fechaReloj, posicion, posMarca };")();

test("fraccion12: 12 horas sin AM/PM", () => {
  assert.equal(R.fraccion12(0, 0), 0);
  assert.equal(R.fraccion12(12, 0), 0);
  assert.equal(R.fraccion12(6, 0), 0.5);
  assert.equal(R.fraccion12(18, 0), 0.5);
  assert.ok(Math.abs(R.fraccion12(5, 47) - (5 + 47 / 60) / 12) < 1e-9);
  assert.ok(R.fraccion12(23, 59) < 1);
});

test("encendida: marcas de horas ya pasadas (12 marcas, de 0 a 11)", () => {
  const f = R.fraccion12(5, 47);
  assert.deepEqual([0, 1, 2, 3, 4, 5, 6, 11].map(i => R.encendida(i, f)), [true, true, true, true, true, true, false, false]);
  assert.equal(R.encendida(0, 0), true);
  assert.equal(R.encendida(1, 0), false);
});

test("fechaReloj en mayúsculas y espaciada", () => {
  assert.equal(R.fechaReloj(new Date(2026, 11, 14)), "LUN · 14 DIC");
  assert.equal(R.fechaReloj(new Date(2027, 0, 6)), "MIÉ · 6 ENE");
});

test("posicion: 12 marcas de arriba (12 h) abajo (11 h) sin hueco", () => {
  assert.equal(R.posMarca(0), 0);
  assert.equal(R.posMarca(11), 1);
  assert.equal(R.posicion(0, 0), 0);
  assert.equal(R.posicion(12, 0), 0);
  assert.ok(Math.abs(R.posicion(5, 30) - 5.5 / 11) < 1e-9);
  assert.equal(R.posicion(11, 0), 1);
  assert.equal(R.posicion(23, 59), 1);   // la última hora espera en la marca de abajo
});

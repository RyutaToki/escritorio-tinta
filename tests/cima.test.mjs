// Pruebas de la lógica pura del panel Cima (plasmoides/org.tinta.cima/contents/ui/Cima.js).
import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";

const src = readFileSync(new URL("../plasmoides/org.tinta.cima/contents/ui/Cima.js", import.meta.url), "utf8")
  .replace(/^\.pragma library.*$/m, "");
const C = new Function(src + "\nreturn { textoIntervalo, pasoIntervalo, semanasMes, claveDia, conNota, sinNota, fechaCorta, fechaLarga, bytesLegibles };")();

test("textoIntervalo", () => {
  assert.equal(C.textoIntervalo(30), "cada 30 min");
  assert.equal(C.textoIntervalo(60), "cada 1 h");
  assert.equal(C.textoIntervalo(90), "cada 1 h 30 min");
  assert.equal(C.textoIntervalo(1440), "cada 24 h");
});

test("pasoIntervalo suma o resta 30 dentro de 30–1440", () => {
  assert.equal(C.pasoIntervalo(60, 1), 90);
  assert.equal(C.pasoIntervalo(60, -1), 30);
  assert.equal(C.pasoIntervalo(30, -1), 30);
  assert.equal(C.pasoIntervalo(1440, 1), 1440);
});

test("semanasMes empieza en lunes y siempre tiene 6 filas", () => {
  const dic = C.semanasMes(2026, 11);
  assert.equal(dic.length, 6);
  assert.deepEqual(dic[0][0], { dia: 30, mes0: 10, anio: 2026, fuera: true });
  assert.deepEqual(dic[0][1], { dia: 1, mes0: 11, anio: 2026, fuera: false });
  assert.equal(C.semanasMes(2026, 1).length, 6);
  assert.ok(dic.every(s => s.length === 7));
  const ene = C.semanasMes(2027, 0);   // 1 ene 2027 es viernes; antes, días de dic 2026
  assert.deepEqual(ene[0][0], { dia: 28, mes0: 11, anio: 2026, fuera: true });
});

test("claveDia como la columna", () => {
  assert.equal(C.claveDia(2026, 11, 4), "2026-12-04");
  assert.equal(C.claveDia(2027, 0, 31), "2027-01-31");
});

test("conNota y sinNota no mutan y limpian claves vacías", () => {
  const n = { "2026-12-16": ["Dentista"] };
  const a = C.conNota(n, "2026-12-16", "Llamar");
  assert.deepEqual(a, { "2026-12-16": ["Dentista", "Llamar"] });
  assert.deepEqual(n, { "2026-12-16": ["Dentista"] });
  assert.deepEqual(C.conNota(n, "2026-12-17", "  "), n);
  const b = C.sinNota(n, "2026-12-16", 0);
  assert.deepEqual(b, {});
  assert.deepEqual(n, { "2026-12-16": ["Dentista"] });
});

test("fechas en español", () => {
  const d = new Date(2026, 11, 14);
  assert.equal(C.fechaCorta(d), "lun 14 dic");
  assert.equal(C.fechaLarga(d), "lunes 14 dic");
  assert.equal(C.fechaCorta(new Date(2026, 11, 16)), "mié 16 dic");
});

test("bytesLegibles", () => {
  assert.equal(C.bytesLegibles(512), "512 B");
  assert.equal(C.bytesLegibles(2516582), "2,4 MB");
  assert.equal(C.bytesLegibles(122880), "120 KB");
  assert.equal(C.bytesLegibles(NaN), "—");
});

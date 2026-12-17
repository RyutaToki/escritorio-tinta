// Pruebas de la lógica del Alt+Tab en abanico (tema/abanico/contents/ui/Abanico.js).
import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";

const cargar = (ruta, nombres) => new Function(readFileSync(new URL(ruta, import.meta.url), "utf8")
  .replace(/^\.pragma library.*$/m, "") + `\nreturn { ${nombres} };`)();
const Ab = cargar("../tema/abanico/contents/ui/Abanico.js", "medidas, puesto, vista");
const An = cargar("../plasmoides/org.tinta.anillo/contents/ui/Anillo.js", "medidas, puesto");

test("medidas y puestos: los mismos que el menú Anillo, con la elegida a las 9", () => {
  const m = Ab.medidas(1920, 1080);
  assert.deepEqual(m, An.medidas(1920, 1080));
  for (const [k, foco] of [[0, 0], [3, 3], [4, 3], [1, 5], [9, 2]])
    assert.deepEqual(Ab.puesto(k, foco, m), An.puesto(k, foco, foco, m));
  assert.equal(Ab.puesto(2, 2, m).grados, 180);
});

test("vista: la miniatura grande cabe a la izquierda del abanico y respeta la proporción", () => {
  const m = Ab.medidas(1920, 1080);
  const v = Ab.vista(1920, 1080, 1600, 900, m);
  assert.ok(v.x >= 0 && v.y >= 0);
  assert.ok(v.x + v.ancho < m.cx - m.radioApps - 40, "no pisa las apps");
  assert.ok(Math.abs(v.ancho / v.alto - 16 / 9) < 0.01);
  const alta = Ab.vista(1920, 1080, 600, 1000, m);              // ventana estrecha y alta
  assert.ok(alta.alto <= 1080 * 0.7 + 1e-9);
  assert.ok(Math.abs(alta.ancho / alta.alto - 0.6) < 0.01);
  const nada = Ab.vista(1920, 1080, 0, 0, m);                   // sin tamaño: no revienta
  assert.ok(nada.ancho > 0 && nada.alto > 0);
});

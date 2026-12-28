// node --test Paquetes/Nucleo/Herramientas/
import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync, readdirSync } from "node:fs";
import { join } from "node:path";
import { RECURSOS, contarReglas, fuentes } from "./generar-listas.mjs";

test("solo cuentan las reglas, no los comentarios ni las líneas vacías", () => {
  assert.equal(contarReglas("// comentario\ncom\n\n*.ck\n  \n!www.ck\n// fin\n"), 3);
});

test("FUENTES.json es lo que sale de los ficheros empaquetados", () => {
  const guardado = JSON.parse(readFileSync(join(RECURSOS, "FUENTES.json"), "utf8"));
  const catalogo = JSON.parse(readFileSync(join(RECURSOS, "catalogo.json"), "utf8"));
  const fecha = guardado.fuentes.find((f) => f.id === "psl").fecha;
  assert.deepEqual(guardado, fuentes(readFileSync(join(RECURSOS, "sufijos.txt")), catalogo, fecha));
});

test("no se empaqueta ningún fichero de datos sin declarar", () => {
  assert.deepEqual(readdirSync(RECURSOS).sort(), ["Ejemplo.ndjson", "FUENTES.json", "apps-conocidas-en.json",
    "apps-conocidas.json", "catalogo.json", "sufijos.txt"]);
});

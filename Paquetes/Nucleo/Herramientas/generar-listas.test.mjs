// node --test Paquetes/Nucleo/Herramientas/
import { test } from "node:test";
import assert from "node:assert/strict";
import { convertir, dominioDeRegla } from "./generar-listas.mjs";

const MUESTRA = [
  "||tracker.example.com^",                 // acepta
  "||ads.example.net^$third-party",         // acepta
  "||a-b.c-d.example.org^",                 // acepta
  "||example.co.uk^",                       // acepta
  "! comentario",                           // descarta
  "||example.com/ruta/pixel.gif",           // descarta: ruta
  "||example.com^$script,third-party",      // descarta: otras opciones
  "@@||permitido.example.com^",             // descarta: excepción
  "example.com##.anuncio",                  // descarta: cosmética
  "||*.example.com^",                       // descarta: comodín
  "||192.168.1.1^",                         // descarta: IP
  "/banner/*/img^",                         // descarta: no es de dominio
];

test("el conversor acepta 4 reglas y descarta 8", () => {
  const aceptadas = MUESTRA.filter((l) => dominioDeRegla(l) !== null);
  assert.equal(aceptadas.length, 4);
  assert.equal(MUESTRA.length - aceptadas.length, 8);
});

test("convertir ordena y quita duplicados", () => {
  assert.deepEqual(convertir("||b.com^\n||a.com^\r\n||b.com^$third-party\n"), ["a.com", "b.com"]);
});

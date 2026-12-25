#!/usr/bin/env node
// Describe la forma de un informe real SIN enseñar su contenido: solo nombres de clave, tipos y
// los valores distintos de unas pocas claves que no identifican a nadie. Nunca imprime dominios
// ni identificadores de apps. Uso: node esquema.mjs <fichero.ndjson>
import { createReadStream } from "node:fs";
import { createInterface } from "node:readline";

const VALORES = new Set(["type", "category", "kind", "initiatedType", "domainType", "domainClassification",
  "contextVerificationType", "identifierType", "outOfProcess"]);
const claves = new Map();   // "tipo de registro · ruta" → { tipos, n, valores }
let lineas = 0, ilegibles = 0;

function anotar(registro, ruta, valor) {
  const k = `${registro} · ${ruta}`;
  const e = claves.get(k) ?? { tipos: new Set(), n: 0, valores: new Set() };
  e.n++;
  e.tipos.add(valor === null ? "null" : Array.isArray(valor) ? "lista" : typeof valor);
  const hoja = ruta.split(".").pop();
  if (VALORES.has(hoja) && typeof valor !== "object" && e.valores.size < 30) e.valores.add(String(valor));
  if (/time/i.test(hoja) && typeof valor === "string") {
    e.valores.add(valor.replace(/\d/g, "9"));   // solo el formato de la fecha
  }
  claves.set(k, e);
  if (valor && typeof valor === "object" && !Array.isArray(valor)) {
    for (const [c, v] of Object.entries(valor)) anotar(registro, `${ruta}.${c}`, v);
  }
}

const fichero = process.argv[2];
if (!fichero) { console.error("Uso: node esquema.mjs <fichero.ndjson>"); process.exit(2); }
for await (const linea of createInterface({ input: createReadStream(fichero, "utf8"), crlfDelay: Infinity })) {
  const t = linea.replace(/^\uFEFF/, "").trim();
  if (!t) continue;
  lineas++;
  let o;
  try { o = JSON.parse(t); } catch { ilegibles++; continue; }
  if (!o || typeof o !== "object" || Array.isArray(o)) { ilegibles++; continue; }
  const registro = typeof o.type === "string" ? o.type : "(sin type)";
  for (const [c, v] of Object.entries(o)) anotar(registro, c, v);
}
console.log(`líneas: ${lineas} · ilegibles: ${ilegibles}`);
for (const [k, e] of [...claves].sort(([a], [b]) => a.localeCompare(b))) {
  const valores = e.valores.size ? `  valores: ${[...e.valores].sort().join(" | ")}` : "";
  console.log(`${k}  [${[...e.tipos].join(", ")}]  ×${e.n}${valores}`);
}

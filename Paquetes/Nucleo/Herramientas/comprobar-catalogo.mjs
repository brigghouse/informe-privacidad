#!/usr/bin/env node
// Comprueba el formato de `catalogo.json`: toda entrada con su fuente, la prueba leída y la fecha.
//   node comprobar-catalogo.mjs         solo el formato, sin red (lo pasa el CI)
//   node comprobar-catalogo.mjs --red   además vuelve a leer cada `fuente` y busca la `prueba` (a mano)
//
// `fuente`   dirección de la propia empresa, su SDK oficial o el registro del dominio.
// `prueba`   texto literal que se leyó allí: el dominio, o el titular si es un registro.
// `titular`  (opcional) otra dirección que confirma de quién es el dominio.
import { readFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const recursos = join(dirname(fileURLToPath(import.meta.url)), "..", "Sources", "Nucleo", "Recursos");
const entradas = JSON.parse(readFileSync(join(recursos, "catalogo.json"), "utf8"));
const fuentes = JSON.parse(readFileSync(join(recursos, "FUENTES.json"), "utf8")).fuentes;

const CATEGORIAS = new Set(["analitica", "publicidad", "atribucion", "fallos", "notificaciones", "social", "pagos",
  "mapas", "infraestructura", "apple", "otros"]);
const RASTREO = new Set(["analitica", "publicidad", "atribucion"]);
const CAMPOS = new Set(["sufijo", "empresa", "servicio", "categoria", "fuente", "prueba", "titular", "revisado"]);
// Un registro dice de quién es un dominio, nunca para qué se usa.
const esRegistro = (url) => /\/domain\/[^/]+$|^https:\/\/dns\.google\//.test(url);
// El SDK de Google guarda estas direcciones partidas en dos cadenas que se intercalan.
const PARTIDAS = new Set(["crashlyticsreports-pa.googleapis.com", "firebaselogging-pa.googleapis.com"]);

const errores = [];
const vistos = new Set();
const hoy = new Date(Date.now() + 86_400_000).toISOString().slice(0, 10);
for (const e of entradas) {
  const falla = (m) => errores.push(`${e.sufijo ?? JSON.stringify(e)}: ${m}`);
  for (const campo of ["sufijo", "empresa", "servicio", "categoria", "fuente", "prueba", "revisado"]) {
    if (typeof e[campo] !== "string" || !e[campo].trim()) falla(`falta «${campo}»`);
  }
  for (const campo of Object.keys(e)) if (!CAMPOS.has(campo)) falla(`campo desconocido «${campo}»`);
  if (!/^[a-z0-9-]+(\.[a-z0-9-]+)+$/.test(e.sufijo ?? "")) falla("sufijo mal escrito");
  if (vistos.has(e.sufijo)) falla("repetido");
  vistos.add(e.sufijo);
  if (!CATEGORIAS.has(e.categoria)) falla(`categoría desconocida «${e.categoria}»`);
  for (const url of [e.fuente, e.titular].filter((u) => u !== undefined)) {
    if (!/^https:\/\/[^\s/]+\/\S*$/.test(url)) falla(`dirección no válida «${url}»`);
  }
  if (!/^\d{4}-\d{2}-\d{2}$/.test(e.revisado ?? "") || Number.isNaN(Date.parse(e.revisado)) || e.revisado > hoy) {
    falla(`fecha no válida «${e.revisado}»`);
  }
  if (RASTREO.has(e.categoria) && esRegistro(e.fuente ?? "")) falla("cuenta como rastreo y su fuente solo prueba el titular");
  if (!esRegistro(e.fuente ?? "") && !PARTIDAS.has(e.sufijo) && !(e.prueba ?? "").includes(e.sufijo) && !e.titular) {
    falla("la prueba no nombra el dominio y no hay «titular»");
  }
}
const declaradas = fuentes.find((f) => f.id === "catalogo")?.entradas;
if (declaradas !== entradas.length) errores.push(`FUENTES.json dice ${declaradas} entradas y hay ${entradas.length}`);

if (process.argv.includes("--red")) {
  const limpiar = (t) => t.replaceAll("\\/", "/").replaceAll("&amp;", "&").toLowerCase();
  const textos = new Map();
  const cola = [...new Set(entradas.map((e) => e.fuente))];
  await Promise.all(Array.from({ length: 8 }, async () => {
    for (let url = cola.pop(); url; url = cola.pop()) {
      if (url.endsWith(".zip")) { console.log(`a mano (binario): ${url}`); continue; }
      try {
        const r = await fetch(url, { signal: AbortSignal.timeout(30_000), headers: { "User-Agent": "Mozilla/5.0" } });
        textos.set(url, r.ok ? limpiar(await r.text()) : r.status);
      } catch (e) { textos.set(url, String(e.message)); }
    }
  }));
  for (const e of entradas) {
    const texto = textos.get(e.fuente);
    if (texto === undefined) continue;
    if (typeof texto !== "string" || !texto.includes(limpiar(e.prueba))) {
      errores.push(`${e.sufijo}: no se encuentra «${e.prueba}» en ${e.fuente}${typeof texto === "number" ? ` (${texto})` : ""}`);
    }
  }
}

if (errores.length) {
  console.error(errores.join("\n"));
  process.exit(1);
}
console.log(`catálogo: ${entradas.length} entradas, todas con fuente, prueba y fecha`);

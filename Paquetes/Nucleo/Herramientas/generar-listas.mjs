#!/usr/bin/env node
// Copia la Public Suffix List sin modificar (MPL-2.0) y escribe `FUENTES.json`, con la procedencia
// de los datos que Reguero empaqueta. El catálogo propio solo se cuenta: se escribe a mano.
// Node 22, sin dependencias.
//
//   node generar-listas.mjs                  descarga la lista y regenera Recursos/
//   node generar-listas.mjs --desde <dir>    usa un fichero ya descargado (public_suffix_list.dat)
import { createHash } from "node:crypto";
import { readFileSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

export const RECURSOS = join(dirname(fileURLToPath(import.meta.url)), "..", "Sources", "Nucleo", "Recursos");
const PSL = { fichero: "public_suffix_list.dat", url: "https://publicsuffix.org/list/public_suffix_list.dat" };

/** Número de reglas de la Public Suffix List: las líneas que no están vacías ni son comentarios. */
export function contarReglas(texto) {
  return texto.split("\n").filter((l) => l.trim() && !l.startsWith("//")).length;
}

/** El contenido de `FUENTES.json`. `sufijos` son los bytes de la lista, y `fecha`, el día en que se tomó. */
export function fuentes(sufijos, catalogo, fecha) {
  const revisado = catalogo.map((e) => e.revisado).sort().pop();
  return { versionListas: revisado, fuentes: [
    { id: "apple", nombre: "Marca de Apple en el propio informe (domainType = 1)",
      url: "https://developer.apple.com/documentation/network/inspecting-app-activity-data",
      licencia: "No aplica", urlLicencia: "", fecha: "", sha256: null, entradas: 0,
      atribucion: "El dato viene en el fichero que exporta iOS; Reguero solo lo muestra." },
    { id: "psl", nombre: "Public Suffix List", url: PSL.url, licencia: "MPL-2.0",
      urlLicencia: "https://mozilla.org/MPL/2.0/", fecha,
      sha256: createHash("sha256").update(sufijos).digest("hex"), entradas: contarReglas(sufijos.toString("utf8")),
      atribucion: "Public Suffix List, de Mozilla y colaboradores (https://publicsuffix.org/). Fichero sin modificar." },
    { id: "catalogo", nombre: "Catálogo propio de Reguero", url: "https://github.com/brigghouse/informe-privacidad",
      licencia: "CC0-1.0", urlLicencia: "https://creativecommons.org/publicdomain/zero/1.0/", fecha: revisado, sha256: null,
      entradas: catalogo.length,
      atribucion: "Escrito por el equipo de Reguero. Cada entrada lleva la dirección leída y la fecha; puede tener errores. / Written by the Reguero team. Each entry records the address we read and the date; it may contain errors." },
  ] };
}

async function main() {
  const i = process.argv.indexOf("--desde");
  let sufijos;
  if (i > 0) sufijos = readFileSync(join(process.argv[i + 1], PSL.fichero));
  else {
    const r = await fetch(PSL.url);
    if (!r.ok) throw new Error(`${PSL.url}: HTTP ${r.status}`);
    sufijos = Buffer.from(await r.arrayBuffer());
  }
  const catalogo = JSON.parse(readFileSync(join(RECURSOS, "catalogo.json"), "utf8"));
  const resultado = fuentes(sufijos, catalogo, new Date().toISOString().slice(0, 10));
  writeFileSync(join(RECURSOS, "sufijos.txt"), sufijos);
  writeFileSync(join(RECURSOS, "FUENTES.json"), JSON.stringify(resultado, null, 2) + "\n");
  for (const f of resultado.fuentes) console.log(`${f.id}: ${f.entradas}`);
}

if (process.argv[1] === fileURLToPath(import.meta.url)) await main();

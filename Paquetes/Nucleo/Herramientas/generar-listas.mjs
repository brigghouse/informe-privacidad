#!/usr/bin/env node
// Genera las listas de dominios que Reguero empaqueta, a partir de EasyPrivacy y EasyList
// (tomadas bajo CC BY-SA 3.0) y copia la Public Suffix List sin modificar (MPL-2.0).
// Node 22, sin dependencias.
//
//   node generar-listas.mjs                  descarga las fuentes y regenera Recursos/
//   node generar-listas.mjs --desde <dir>    usa ficheros ya descargados (easyprivacy.txt,
//                                            easylist_adservers.txt, public_suffix_list.dat)
//
// Solo se aceptan reglas de dominio puro: `||dominio^` con `$third-party` opcional. Todo lo
// demás (rutas, comodines, excepciones, otras opciones, reglas cosméticas) se descarta.
import { createHash } from "node:crypto";
import { readFileSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

export const FUENTES = [
  { id: "easyprivacy", fichero: "easyprivacy.txt", salida: "rastreo.txt", nombre: "EasyPrivacy",
    url: "https://easylist.to/easylist/easyprivacy.txt" },
  { id: "easylist", fichero: "easylist_adservers.txt", salida: "publicidad.txt", nombre: "EasyList (servidores de anuncios)",
    url: "https://raw.githubusercontent.com/easylist/easylist/master/easylist/easylist_adservers.txt" },
  { id: "psl", fichero: "public_suffix_list.dat", salida: "sufijos.txt", nombre: "Public Suffix List",
    url: "https://publicsuffix.org/list/public_suffix_list.dat" },
];

const REGLA = /^\|\|([a-z0-9](?:[a-z0-9-]*[a-z0-9])?(?:\.[a-z0-9](?:[a-z0-9-]*[a-z0-9])?)+)\^(?:\$third-party)?$/;
const IP = /^\d+\.\d+\.\d+\.\d+$/;

/** Devuelve el dominio de una regla de dominio puro, o null si la regla no lo es. */
export function dominioDeRegla(linea) {
  const m = REGLA.exec(linea.trim());
  if (!m || IP.test(m[1])) return null;
  return m[1];
}

/** Convierte el texto de una lista Adblock en dominios únicos y ordenados. */
export function convertir(texto) {
  const dominios = new Set();
  for (const linea of texto.split(/\r?\n/)) {
    const d = dominioDeRegla(linea);
    if (d) dominios.add(d);
  }
  return [...dominios].sort();
}

function cabecera(f, fecha, n) {
  return [
    `# ${f.nombre}: ${n} dominios. Generado el ${fecha} por Herramientas/generar-listas.mjs.`,
    `# Fuente: ${f.url}`,
    "# Obra derivada de EasyList/EasyPrivacy, de «The EasyList authors (https://easylist.to/)»,",
    "# usada y publicada bajo Creative Commons Attribution-ShareAlike 3.0 Unported",
    "# (https://creativecommons.org/licenses/by-sa/3.0/). Cambio respecto al original: solo se",
    "# conservan las reglas de dominio puro, reducidas al nombre del dominio.",
    "",
  ].join("\n");
}

async function main() {
  const aqui = dirname(fileURLToPath(import.meta.url));
  const recursos = join(aqui, "..", "Sources", "Nucleo", "Recursos");
  const i = process.argv.indexOf("--desde");
  const desde = i > 0 ? process.argv[i + 1] : null;
  const fecha = new Date().toISOString().slice(0, 10);
  const fuentes = [{
    id: "apple", nombre: "Marca de Apple en el propio informe (domainType = 1)",
    url: "https://developer.apple.com/documentation/network/inspecting-app-activity-data",
    licencia: "No aplica", urlLicencia: "", fecha: "", sha256: null, entradas: 0,
    atribucion: "El dato viene en el fichero que exporta iOS; Reguero solo lo muestra.",
  }];
  for (const f of FUENTES) {
    let datos;
    if (desde) datos = readFileSync(join(desde, f.fichero));
    else {
      const r = await fetch(f.url);
      if (!r.ok) throw new Error(`${f.url}: HTTP ${r.status}`);
      datos = Buffer.from(await r.arrayBuffer());
    }
    const sha256 = createHash("sha256").update(datos).digest("hex");
    if (f.id === "psl") {
      writeFileSync(join(recursos, f.salida), datos);
      const n = datos.toString("utf8").split("\n").filter((l) => l.trim() && !l.startsWith("//")).length;
      fuentes.push({ id: f.id, nombre: f.nombre, url: f.url, licencia: "MPL-2.0",
        urlLicencia: "https://mozilla.org/MPL/2.0/", fecha, sha256, entradas: n,
        atribucion: "Public Suffix List, de Mozilla y colaboradores (https://publicsuffix.org/). Fichero sin modificar." });
    } else {
      const dominios = convertir(datos.toString("utf8"));
      writeFileSync(join(recursos, f.salida), cabecera(f, fecha, dominios.length) + dominios.join("\n") + "\n");
      fuentes.push({ id: f.id, nombre: f.nombre, url: f.url, licencia: "CC BY-SA 3.0",
        urlLicencia: "https://creativecommons.org/licenses/by-sa/3.0/", fecha, sha256, entradas: dominios.length,
        atribucion: "The EasyList authors (https://easylist.to/). Modificado: solo reglas de dominio puro, reducidas al nombre del dominio. / Modified: plain-domain rules only, reduced to the domain name." });
    }
  }
  const catalogo = JSON.parse(readFileSync(join(recursos, "catalogo.json"), "utf8"));
  const revisado = catalogo.map((e) => e.revisado).sort().pop() ?? fecha;
  fuentes.push({ id: "catalogo", nombre: "Catálogo propio de Reguero", url: "https://github.com/brigghouse/informe-privacidad",
    licencia: "CC0-1.0", urlLicencia: "https://creativecommons.org/publicdomain/zero/1.0/", fecha: revisado, sha256: null,
    entradas: catalogo.length,
    atribucion: "Escrito por el equipo de Reguero. Cada entrada lleva la dirección leída y la fecha; puede tener errores. / Written by the Reguero team. Each entry records the address we read and the date; it may contain errors." });
  writeFileSync(join(recursos, "FUENTES.json"), JSON.stringify({ versionListas: fecha, fuentes }, null, 2) + "\n");
  for (const f of fuentes) console.log(`${f.id}: ${f.entradas}`);
}

if (process.argv[1] === fileURLToPath(import.meta.url)) await main();

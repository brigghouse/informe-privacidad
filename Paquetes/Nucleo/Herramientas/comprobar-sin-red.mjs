// Falla si el código de la app o del núcleo usa la red. Node 22, sin dependencias.
// Uso: node Paquetes/Nucleo/Herramientas/comprobar-sin-red.mjs [carpeta…]
import { readdirSync, readFileSync, statSync } from "node:fs";
import { dirname, join, relative } from "node:path";
import { fileURLToPath } from "node:url";

const raiz = join(dirname(fileURLToPath(import.meta.url)), "../../..");
const carpetas = process.argv.length > 2
  ? process.argv.slice(2) : [join(raiz, "Reguero"), join(raiz, "Paquetes/Nucleo/Sources")];
const prohibido = [
  /\bURLSession\b/, /\bURLRequest\b/, /\bNSURLConnection\b/, /\bimport\s+(Network|WebKit|CFNetwork|SafariServices|CloudKit|MultipeerConnectivity)\b/,
  /\bWKWebView\b/, /\bNWConnection\b/, /\bCFStreamCreatePair|\bCFSocket|\bsocket\s*\(/, /\bAsyncImage\b/, /\bgetaddrinfo\b/,
  /contentsOf:\s*URL\(string:/,
];
let ficheros = 0;
const fallos = [];
function recorrer(ruta) {
  for (const nombre of readdirSync(ruta)) {
    const hijo = join(ruta, nombre);
    if (statSync(hijo).isDirectory()) { recorrer(hijo); continue; }
    if (!/\.(swift|m|mm|h|c)$/.test(nombre)) continue;
    ficheros += 1;
    readFileSync(hijo, "utf8").split("\n").forEach((linea, i) => {
      if (prohibido.some((r) => r.test(linea))) fallos.push(`${relative(raiz, hijo)}:${i + 1}: ${linea.trim()}`);
    });
  }
}
carpetas.forEach(recorrer);
if (ficheros === 0) { console.error("No se revisó ningún fichero."); process.exit(1); }
if (fallos.length) { console.error("El código usa la red:\n" + fallos.join("\n")); process.exit(1); }
console.log(`Sin red: ${ficheros} ficheros revisados.`);

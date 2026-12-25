#!/usr/bin/env node
// Escribe el informe de ejemplo (Sources/Nucleo/Recursos/Ejemplo.ndjson) y los ficheros de
// prueba (Tests/NucleoTests/Fixtures/). Determinista: semilla fija, sin reloj. Regenerarlo no
// debe cambiar nada. Node 22, sin dependencias.
//
// Todo es inventado: 14 apps ficticias `com.example.*`, una semana del 2 al 8 de noviembre de
// 2026 en hora de Madrid (UTC+1). Los dominios de terceros son reales para que casen con las
// listas y el catálogo; los propios de cada app usan example.com, example.net y example.org.
import { mkdirSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const SEMILLA = 20261224;
const DIA0 = Date.UTC(2026, 10, 1, 23, 0, 0); // 2026-11-02T00:00:00+01:00

function azar(semilla) {
  let a = semilla >>> 0;
  return () => {
    a = (a + 0x6d2b79f5) >>> 0;
    let t = a;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}
const r = azar(SEMILLA);
const entre = (a, b) => a + Math.floor(r() * (b - a + 1));
const hex = (n) => Array.from({ length: n }, () => "0123456789ABCDEF"[entre(0, 15)]).join("");
const uuid = () => `${hex(8)}-${hex(4)}-4${hex(3)}-A${hex(3)}-${hex(12)}`;
const dos = (n) => String(n).padStart(2, "0");

/** Hora de Madrid con milisegundos y desplazamiento, como en los registros de acceso. */
function local(ms) {
  const d = new Date(ms + 3600_000);
  return `${d.getUTCFullYear()}-${dos(d.getUTCMonth() + 1)}-${dos(d.getUTCDate())}T${dos(d.getUTCHours())}:` +
    `${dos(d.getUTCMinutes())}:${dos(d.getUTCSeconds())}.${String(d.getUTCMilliseconds()).padStart(3, "0")}+01:00`;
}
/** UTC sin fracción, como en los registros de red. */
const utc = (ms) => new Date(Math.floor(ms / 1000) * 1000).toISOString().replace(".000Z", "Z");

const app = (n) => `com.example.${n}`;
const DURACION = { // segundos, mínimo y máximo
  location: [5, 120], camera: [10, 300], microphone: [20, 600], photos: [2, 30],
  contacts: [1, 5], mediaLibrary: [5, 60], screenRecording: [300, 900],
};
// [app, categoría, sesiones]. Suman 300 sesiones normales; hay 2 especiales más abajo.
const SENSORES = [
  ["tiempo", "location", 80], ["mapas", "location", 40], ["deporte", "location", 30],
  ["mensajes", "contacts", 20], ["mensajes", "camera", 10], ["mensajes", "photos", 12],
  ["mensajes", "microphone", 8], ["fotos", "photos", 25], ["fotos", "camera", 15],
  ["videollamadas", "camera", 6], ["videollamadas", "microphone", 6],
  ["videollamadas", "screenRecording", 2], ["musica", "mediaLibrary", 20],
  ["linterna", "camera", 12], ["linterna", "location", 5], ["compras", "location", 5],
  ["compras", "camera", 2], ["noticias", "location", 2],
];

function acceso(nombre, categoria, inicio, fin) {
  const id = uuid();
  const base = { accessor: { identifier: app(nombre), identifierType: "bundleID" }, category: categoria, identifier: id };
  if (categoria === "screenRecording") base.broadcaster = { identifier: app(nombre), identifierType: "bundleID" };
  return [
    { ms: inicio, o: { ...base, kind: "intervalBegin", timeStamp: local(inicio), type: "access" } },
    { ms: fin, o: { ...base, kind: "intervalEnd", timeStamp: local(fin), type: "access" } },
  ];
}

function accesos() {
  const lista = [];
  for (const [nombre, categoria, n] of SENSORES) {
    for (let i = 0; i < n; i++) {
      // Entre las 07:00 y las 22:30: ninguna sesión normal toca la madrugada.
      const inicio = DIA0 + entre(0, 6) * 86_400_000 + entre(7 * 3600, 22 * 3600 + 1800) * 1000 + entre(0, 999);
      const [min, max] = DURACION[categoria];
      lista.push(...acceso(nombre, categoria, inicio, inicio + entre(min, max) * 1000 + entre(0, 999)));
    }
  }
  // Micrófono durante 45 minutos: jueves 5, de 18:00 a 18:45.
  const largo = DIA0 + 3 * 86_400_000 + 18 * 3600_000;
  lista.push(...acceso("videollamadas", "microphone", largo, largo + 45 * 60_000));
  // La única sesión de madrugada: sábado 7, de 03:10 a 03:12.
  const noche = DIA0 + 5 * 86_400_000 + (3 * 3600 + 10 * 60) * 1000;
  lista.push(...acceso("juego", "microphone", noche, noche + 120_000));
  return lista.sort((a, b) => a.ms - b.ms).map((x) => x.o);
}

const G = "Google LLC", M = "Meta Platforms, Inc.";
// dominio: [dueño según Apple, domainType]
const TERCEROS = {
  "app-measurement.com": [G, 1], "googleads.g.doubleclick.net": [G, 1], "securepubads.g.doubleclick.net": [G, 1],
  "pubads.g.doubleclick.net": [G, 1], "www.google-analytics.com": [G, 1], "www.googletagmanager.com": [G, 2],
  "firebaseinstallations.googleapis.com": [G, 2], "graph.facebook.com": [M, 1], "connect.facebook.net": [M, 2],
  "conversions.appsflyer.com": ["AppsFlyer Ltd.", 1], "app.adjust.com": ["Adjust GmbH", 1],
  "api2.branch.io": ["", 2], "api.mixpanel.com": ["", 2], "api.amplitude.com": ["", 2],
  "ms.applovin.com": ["", 2], "config.unityads.unity3d.com": ["", 2],
  "sb.scorecardresearch.com": ["comScore, Inc.", 1], "cdn.taboola.com": ["Taboola, Inc.", 1],
  "c.amazon-adsystem.com": ["Amazon Technologies, Inc.", 1], "static.criteo.net": ["Criteo SA", 1],
  "o123.ingest.sentry.io": ["", 2], "api.mapbox.com": ["", 2], "api.revenuecat.com": ["", 2],
  "d1abc.cloudfront.net": ["", 2], "gateway.icloud.com": ["Apple Inc.", 2], "p01-content.icloud.com": ["Apple Inc.", 2],
  "api.push.apple.com": ["Apple Inc.", 2], "gspe1-ssl.ls.apple.com": ["Apple Inc.", 2],
};
// Dominios por app. `app-measurement.com` lo contactan exactamente 6 apps.
const RED = {
  linterna: ["app-measurement.com", "googleads.g.doubleclick.net", "graph.facebook.com", "conversions.appsflyer.com",
    "app.adjust.com", "api2.branch.io", "api.mixpanel.com", "ms.applovin.com", "config.unityads.unity3d.com",
    "api.linterna.example.com", "firebaseinstallations.googleapis.com"],
  juego: ["app-measurement.com", "googleads.g.doubleclick.net", "ms.applovin.com", "config.unityads.unity3d.com",
    "graph.facebook.com", "api.juego.example.net", "cdn.juego.example.net", "partidas.juego.example.net",
    "firebaseinstallations.googleapis.com"],
  compras: ["app-measurement.com", "graph.facebook.com", "conversions.appsflyer.com", "api.amplitude.com",
    "api.compras.example.com", "img.compras.example.com", "pagos.compras.example.com", "buscar.compras.example.com"],
  noticias: ["app-measurement.com", "securepubads.g.doubleclick.net", "sb.scorecardresearch.com", "cdn.taboola.com",
    "c.amazon-adsystem.com", "api.noticias.example.com", "img.noticias.example.com", "video.noticias.example.net",
    "o123.ingest.sentry.io"],
  deporte: ["app-measurement.com", "api.mixpanel.com", "app.adjust.com", "api.deporte.example.com",
    "rutas.deporte.example.com", "api.mapbox.com"],
  tiempo: ["app-measurement.com", "googleads.g.doubleclick.net", "pubads.g.doubleclick.net", "api.tiempo.example.com",
    "radar.tiempo.example.com", "avisos.tiempo.example.net"],
  mapas: ["api.mapas.example.com", "teselas.mapas.example.com", "trafico.mapas.example.net", "api.mapbox.com",
    "gspe1-ssl.ls.apple.com"],
  mensajes: ["chat.mensajes.example.com", "media.mensajes.example.net", "llamadas.mensajes.example.net",
    "api.push.apple.com"],
  banco: ["api.banco.example.com", "acceso.banco.example.com", "avisos.banco.example.com", "gateway.icloud.com"],
  fotos: ["api.fotos.example.com", "cdn.fotos.example.net", "p01-content.icloud.com", "api.revenuecat.com"],
  musica: ["api.musica.example.com", "audio.musica.example.net", "caratulas.musica.example.net", "api.amplitude.com",
    "graph.facebook.com", "d1abc.cloudfront.net"],
  notas: ["sync.notas.example.com", "gateway.icloud.com"],
  videollamadas: ["api.videollamadas.example.com", "turn.videollamadas.example.net", "o123.ingest.sentry.io",
    "api.push.apple.com"],
  navegador: ["buscador.example.com", "sugerencias.buscador.example.com"],
};
// Lo que el usuario abrió en el navegador: [web, dominio contactado desde esa web].
const WEBS = [
  ["periodico.example.org", "www.periodico.example.org"], ["periodico.example.org", "www.google-analytics.com"],
  ["periodico.example.org", "static.criteo.net"], ["periodico.example.org", "cdn.taboola.com"],
  ["tienda.example.org", "www.tienda.example.org"], ["tienda.example.org", "cdn.tienda.example.org"],
  ["tienda.example.org", "connect.facebook.net"], ["tienda.example.org", "www.googletagmanager.com"],
];

function red() {
  const lista = [];
  const registros = (nombre, dominio, contexto) => {
    const [dueno, tipo] = TERCEROS[dominio] ?? ["", 2];
    const diaFijo = entre(0, 6); // cada par aparece al menos un día
    for (let dia = 0; dia < 7; dia++) {
      if (dia !== diaFijo && r() < 0.12) continue;
      for (let tramo = 0; tramo < 2; tramo++) { // mañana y tarde
        if (tramo === 1 && r() < 0.35) continue;
        const base = DIA0 + dia * 86_400_000 + (tramo === 0 ? 8 : 15) * 3600_000;
        const primera = base + entre(0, 4 * 3600) * 1000;
        const ultima = primera + entre(0, 3 * 3600) * 1000;
        lista.push({ ms: ultima, o: {
          domain: dominio, firstTimeStamp: utc(primera), context: contexto, timeStamp: utc(ultima),
          domainType: tipo, initiatedType: contexto ? "NonAppInitiated" : "AppInitiated",
          hits: entre(1, 40), type: "networkActivity", domainOwner: dueno, bundleID: app(nombre),
        } });
      }
    }
  };
  for (const [nombre, dominios] of Object.entries(RED)) for (const d of dominios) registros(nombre, d, "");
  for (const [web, dominio] of WEBS) registros("navegador", dominio, web);
  return lista.sort((a, b) => a.ms - b.ms).map((x) => x.o);
}

const ndjson = (objetos) => objetos.map((o) => JSON.stringify(o)).join("\n") + "\n";

function fixtures() {
  const acc = (id, kind, t, extra = {}) => ({ accessor: { identifier: "com.example.app", identifierType: "bundleID" },
    category: "camera", identifier: id, kind, timeStamp: t, type: "access", ...extra });
  const net = (extra = {}) => ({ domain: "example.com", firstTimeStamp: "2021-06-06T16:15:59Z", context: "",
    timeStamp: "2021-06-06T16:17:10Z", domainType: 2, initiatedType: "AppInitiated", hits: 3,
    type: "networkActivity", domainOwner: "", bundleID: "com.example.app", ...extra });
  return {
    // Los dos tipos de registro con las claves y los formatos de fecha de la documentación de Apple.
    "minimo.ndjson": ndjson([
      { accessor: { identifier: "com.example.calendar", identifierType: "bundleID" }, category: "contacts",
        identifier: "6FD9A6E9-B3F0-4A0A-9B62-6E0A1D2C3B4F", kind: "intervalBegin",
        timeStamp: "2021-08-06T15:46:13.532-07:00", type: "access" },
      { accessor: { identifier: "com.example.calendar", identifierType: "bundleID" }, category: "contacts",
        identifier: "6FD9A6E9-B3F0-4A0A-9B62-6E0A1D2C3B4F", kind: "intervalEnd",
        timeStamp: "2021-08-06T15:46:14.031-07:00", type: "access" },
      { domain: "example.com", firstTimeStamp: "2021-06-06T16:15:59Z", context: "", timeStamp: "2021-06-06T16:17:10Z",
        domainType: 2, initiatedType: "AppInitiated", hits: 3, type: "networkActivity", domainOwner: "",
        bundleID: "com.example.calendar" },
    ]),
    // BOM, CRLF, línea vacía, línea rota, `type` y categoría desconocidos, huérfanos y claves extra.
    "sucio.ndjson": "\uFEFF" + [
      JSON.stringify(acc("A1", "intervalBegin", "2026-11-02T10:00:00.000+01:00")),
      JSON.stringify(acc("A1", "intervalEnd", "2026-11-02T10:05:00.000+01:00")),
      "",
      '{"type":"access","accessor":{"identifier":"com.example.app"},"categ',
      JSON.stringify({ type: "futuro", dato: 1 }),
      JSON.stringify(acc("A2", "intervalBegin", "2026-11-02T11:00:00+01:00", { category: "bluetooth" })),
      JSON.stringify(acc("A3", "intervalEnd", "2026-11-02T12:00:00Z")),
      "   ",
      JSON.stringify(net({ domain: "Tracker.Example.COM.", domainType: 1, contextVerificationType: 3,
        domainClassification: 2, claveNueva: { a: 1 } })),
      "esto no es JSON",
      JSON.stringify(acc("A4", "intervalBegin", "no-es-una-fecha")),
    ].join("\r\n") + "\r\n",
    // Formato de las betas de iOS 15: cabecera `_marker`, `timestamp` en minúsculas y `kind: event`.
    "beta.ndjson": ndjson([
      { _marker: "<metadata>", exportTimestamp: "2021-07-01T10:00:00.000+02:00" },
      { accessor: { identifier: "com.example.app", identifierType: "bundleID" }, category: "photos",
        identifier: "B1", kind: "event", timestamp: "2021-07-01T09:30:00.250+02:00", type: "access", outOfProcess: true },
      { accessor: { identifier: "com.example.app", identifierType: "bundleID" }, category: "location",
        identifier: "B2", kind: "event", timestamp: "2021-07-01T09:31:00+0200", type: "access", outOfProcess: false },
      net({ timestamp: "2021-07-01T07:00:00Z", timeStamp: undefined, firstTimeStamp: undefined }),
    ]),
    "vacio.ndjson": "",
    "no-es-informe.json": JSON.stringify({ nombre: "otra cosa", lista: [1, 2, 3], anidado: { a: true } }, null, 2) + "\n",
  };
}

const aqui = dirname(fileURLToPath(import.meta.url));
const a = accesos();
const n = red();
writeFileSync(join(aqui, "..", "Sources", "Nucleo", "Recursos", "Ejemplo.ndjson"), ndjson([...a, ...n]));
const dir = join(aqui, "..", "Tests", "NucleoTests", "Fixtures");
mkdirSync(dir, { recursive: true });
for (const [nombre, texto] of Object.entries(fixtures())) writeFileSync(join(dir, nombre), texto);
// Recuento independiente del de Swift, para la tabla escrita a mano de las pruebas.
const pares = new Set(n.map((x) => x.bundleID + " " + x.domain));
console.log(JSON.stringify({ registrosAcceso: a.length, sesiones: a.length / 2, registrosRed: n.length,
  apps: new Set([...a.map((x) => x.accessor.identifier), ...n.map((x) => x.bundleID)]).size,
  dominios: new Set(n.map((x) => x.domain)).size, paresAppDominio: pares.size,
  vecesTotales: n.reduce((s, x) => s + x.hits, 0) }));

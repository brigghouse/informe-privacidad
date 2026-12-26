# Licencias de los datos que empaqueta `Nucleo`

El código de este paquete está bajo la licencia MIT del repositorio. Los ficheros de
`Sources/Nucleo/Recursos/` son **datos que la app lee**, no código, y cada uno tiene su licencia.
La app muestra esta misma información en «Fuentes y licencias» a partir de `FUENTES.json`
(`Fuentes.todas()`), que además guarda la fecha y el SHA-256 de cada fichero original.

| Fichero | Qué es | Origen | Licencia |
|---|---|---|---|
| `rastreo.txt` | Dominios de EasyPrivacy | <https://easylist.to/easylist/easyprivacy.txt> | CC BY-SA 3.0 |
| `publicidad.txt` | Servidores de anuncios de EasyList | <https://github.com/easylist/easylist> (`easylist/easylist_adservers.txt`) | CC BY-SA 3.0 |
| `sufijos.txt` | Public Suffix List, sin modificar | <https://publicsuffix.org/list/public_suffix_list.dat> | MPL-2.0 |
| `catalogo.json` | Catálogo propio de empresas y servicios | Obra del equipo de Reguero | CC0-1.0 |
| `apps-conocidas.json`, `apps-conocidas-en.json` | Nombres de apps por identificador; el segundo, los que cambian en inglés | Obra del equipo de Reguero | CC0-1.0 |
| `Ejemplo.ndjson` | Informe de ejemplo sintético | Generado por `Herramientas/generar-ejemplo.mjs` | CC0-1.0 |
| `FUENTES.json` | Procedencia de lo anterior | Generado por `Herramientas/generar-listas.mjs` | CC0-1.0 |

## EasyPrivacy y EasyList

`rastreo.txt` y `publicidad.txt` son obras derivadas de EasyPrivacy y EasyList.

- Autores: **The EasyList authors (<https://easylist.to/>)**.
- Licencia de origen: doble, GNU GPL versión 3 o posterior, o Creative Commons
  Attribution-ShareAlike 3.0 Unported o posterior, a elección de quien las usa
  (<https://easylist.to/pages/licence.html>, leída el 2026-12-25).
- **Aquí se toman y se publican bajo Creative Commons Attribution-ShareAlike 3.0 Unported**
  (<https://creativecommons.org/licenses/by-sa/3.0/>). Quien reutilice estos dos ficheros debe
  mantener la atribución y compartir sus cambios bajo la misma licencia.
- Cambios respecto al original: solo se conservan las reglas de dominio puro (`||dominio^`, con
  `$third-party` opcional) y de cada una queda solo el nombre del dominio, ordenado y sin
  repetidos. Todo lo demás (rutas, excepciones, reglas cosméticas, otras opciones) se descarta.
  El guion que lo hace es `Herramientas/generar-listas.mjs`.
- Que un dominio esté en estas listas significa que sus autores lo consideran de rastreo o de
  publicidad. Reguero lo muestra como «señal» con el nombre de la lista y no afirma nada más.

## Public Suffix List

`sufijos.txt` es una copia sin modificar de la Public Suffix List (Mozilla y colaboradores),
bajo la Mozilla Public License 2.0 (<https://mozilla.org/MPL/2.0/>). El aviso de licencia está en
la cabecera del propio fichero. Reguero solo usa su sección ICANN, y lo decide al leerla.

## Catálogo propio

`catalogo.json` lo ha escrito el equipo. No se ha copiado ninguna entrada de Tracker Radar, TrackerDB,
WhoTracks.me, Disconnect ni Exodus. Se nombra a cada empresa como hecho («este dominio es de tal
servicio»), sin calificativos. La app dice que puede tener errores.

**Qué se ha comprobado (2026-12-26).** Las 204 entradas. Cada una lleva en `fuente` la dirección leída,
en `prueba` el texto literal que se encontró allí y en `revisado` la fecha. Las fuentes son la
documentación o las declaraciones de la propia empresa, el código de su SDK oficial o el registro del
dominio (RDAP o DNS). Lo que no se pudo confirmar se quitó. Un registro solo prueba el titular: esas
entradas nunca cuentan como rastreo. `Herramientas/comprobar-catalogo.mjs` vigila el formato en cada CI
y, con `--red`, vuelve a leer las fuentes.

## Dominios reales en el informe de ejemplo

Las 14 apps del ejemplo son ficticias (`com.example.*`). Los dominios de terceros que aparecen
(Google, Meta, AppsFlyer…) son reales para que casen con las listas y el catálogo; el ejemplo no
afirma que ninguna app real los use.

# Diseno

| Fichero | Qué es | Licencia |
|---|---|---|
| `huellas.svg` | Glifo `footprint` relleno de Material Symbols (paquete `@material-symbols/svg-400`), sin modificar | Google, Apache 2.0 |
| `icono.py` | Genera el icono en claro, oscuro y tintado dentro de `Assets.xcassets` | MIT |
| `tienda/` | Capturas y textos de la App Store | MIT |

El icono recorta, centra y colorea el glifo. Para regenerarlo: `python3 Diseno/icono.py`
(necesita `rsvg-convert` y Pillow).

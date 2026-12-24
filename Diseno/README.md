# Diseno

Recursos de identidad de Reguero. La especificación completa está en `DISENO.md` del equipo.

| Fichero | Qué es | Licencia |
|---|---|---|
| `icono.svg` | Icono de la app, fuente vectorial | Obra propia del equipo, CC0 1.0 |
| `AppIcon-1024.png` | Icono 1024 × 1024, sRGB, sin canal alfa | Obra propia, CC0 1.0 |
| `lamina.svg`, `lamina.png` | Lámina de identidad: paleta, tipografía y marcas en claro y oscuro | Obra propia, CC0 1.0 |
| `contrastes.py` | Calcula las razones de contraste WCAG de la paleta | Obra propia, CC0 1.0 |
| `fuentes/AtkinsonHyperlegibleNext-*.ttf` | Atkinson Hyperlegible Next 2.001 | SIL OFL 1.1, `fuentes/OFL-AtkinsonHyperlegibleNext.txt` |
| `fuentes/AtkinsonHyperlegibleMono-*.ttf` | Atkinson Hyperlegible Mono 2.001 | SIL OFL 1.1, `fuentes/OFL-AtkinsonHyperlegibleMono.txt` |

## Tipografías

Copyright 2020-2024 The Atkinson Hyperlegible Next Project Authors
(https://github.com/googlefonts/atkinson-hyperlegible-next) y The Atkinson Hyperlegible Mono
Project Authors (https://github.com/googlefonts/atkinson-hyperlegible-next-mono). Ficheros sin
modificar, tomados de la carpeta `fonts/ttf/` de cada repositorio el 2026-12-24.

SHA-256:

```
51ad68fafd7ec68051f64983c9c23182a7084268b5cdb0a154dbd53ade079da6  fuentes/AtkinsonHyperlegibleMono-Bold.ttf
2c9a7b9fabebd5c746a808d8a1ef2f52e618850caad6ec4fd9f5c48f56e1c1af  fuentes/AtkinsonHyperlegibleMono-Regular.ttf
445281bbc922d68229fe17d6b57f94d9b6ef66cf65017d0b1e14c3cfe5db4794  fuentes/AtkinsonHyperlegibleNext-ExtraBold.ttf
88ed5c31a71584c7772963b02d04bef1eb7e3d2e9c8b9cb204339b1f82cf432c  fuentes/AtkinsonHyperlegibleNext-Regular.ttf
8e2fff779f35ac25239656bb0f3b2bd35959a2009e3dd21a12141c3b9030362b  fuentes/AtkinsonHyperlegibleNext-SemiBold.ttf
```

## Cómo se regenera

```
rsvg-convert -w 1024 -h 1024 icono.svg -o /tmp/i.png
convert /tmp/i.png -background '#0A1219' -alpha remove -alpha off -strip PNG24:AppIcon-1024.png
rsvg-convert lamina.svg -o lamina.png      # necesita las dos tipografías instaladas
python3 contrastes.py
```

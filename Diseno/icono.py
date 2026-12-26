#!/usr/bin/env python3
"""Genera el icono de la app en claro, oscuro y tintado a partir de `huellas.svg` (Material Symbols,
`footprint` relleno, Apache 2.0). Necesita rsvg-convert y Pillow. Uso: python3 Diseno/icono.py"""
import io
import pathlib
import re
import subprocess

from PIL import Image

AQUI = pathlib.Path(__file__).parent
DESTINO = AQUI.parent / "Reguero/Recursos/Assets.xcassets/AppIcon.appiconset"
TRAZO = re.search(r'<path d="([^"]+)"', (AQUI / "huellas.svg").read_text())[1]
VARIANTES = {
    "claro": ("#1693A8", "#0A6E81", "#FFFFFF", "#FFFFFF"),
    "oscuro": ("#26282B", "#121315", "#6AD3E6", "#36AFC6"),
    "tintado": ("#000000", "#000000", "#FFFFFF", "#C8C8C8"),
}
LADO = 1024
ALTO = 640  # alto del glifo: 62 % del icono


def dibujar(svg):
    return Image.open(io.BytesIO(subprocess.run(
        ["rsvg-convert", "-w", str(LADO), "-h", str(LADO)], input=svg.encode(), capture_output=True, check=True
    ).stdout)).convert("RGBA")


def glifo(transformacion, relleno="#000"):
    return f'<g transform="{transformacion}" fill="{relleno}"><path d="{TRAZO}"/></g>'


def lienzo(cuerpo):
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {LADO} {LADO}">{cuerpo}</svg>'


# El glifo no llena su caja: se mide lo dibujado y se centra eso, no la caja.
x0, y0, x1, y1 = dibujar(lienzo(glifo("translate(32 992)"))).getbbox()
escala = ALTO / (y1 - y0)
cx, cy = (x0 + x1) / 2 - 32, (y0 + y1) / 2 - 992
colocar = f"translate({LADO / 2 - cx * escala:.2f} {LADO / 2 - cy * escala:.2f}) scale({escala:.4f})"

for nombre, (arriba, abajo, glifo_arriba, glifo_abajo) in VARIANTES.items():
    degradados = "".join(
        f'<linearGradient id="{i}" gradientUnits="userSpaceOnUse" x1="0" y1="{a}" x2="0" y2="{b}">'
        f'<stop stop-color="{c}"/><stop offset="1" stop-color="{d}"/></linearGradient>'
        for i, a, b, c, d in (("f", 0, LADO, arriba, abajo), ("g", 192, 832, glifo_arriba, glifo_abajo))
    )
    huellas = f'<mask id="m">{glifo(colocar, "#fff")}</mask><rect width="{LADO}" height="{LADO}" fill="url(#g)" mask="url(#m)"/>'
    svg = lienzo(f'<defs>{degradados}</defs><rect width="{LADO}" height="{LADO}" fill="url(#f)"/>{huellas}')
    dibujar(svg).convert("RGB").save(DESTINO / f"icono-{nombre}.png")

#!/usr/bin/env python3
"""Razones de contraste WCAG 2 de la paleta de Reguero (DISENO.md, sección 5)."""

def _lin(c):
    c /= 255
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4

def luminancia(h):
    h = h.lstrip('#')
    r, g, b = (int(h[i:i + 2], 16) for i in (0, 2, 4))
    return 0.2126 * _lin(r) + 0.7152 * _lin(g) + 0.0722 * _lin(b)

def contraste(a, b):
    x, y = sorted((luminancia(a), luminancia(b)), reverse=True)
    return (x + 0.05) / (y + 0.05)

PALETA = {
    'claro': dict(fondo='#ECEFF1', superficie='#FAFBFC', hundido='#DFE5E9', linea='#8A98A3',
                  lineaSuave='#CBD3D9', tinta='#0F1B25', tinta2='#3D4C58', tinta3='#566572',
                  tinte='#B4105A', tinteRelleno='#C4166A', sobreTinte='#FFFFFF', tinteMarca='#C4166A',
                  tinteVelo='#F6DCE8', agua='#1C6FA8', aguaMarca='#1C6FA8', aguaVelo='#D9E6EE',
                  oxido='#9C3410', oxidoVelo='#F6E1D8'),
    'oscuro': dict(fondo='#0A1117', superficie='#121C25', hundido='#060B0F', linea='#6B7B88',
                   lineaSuave='#283642', tinta='#E9EEF2', tinta2='#AEBBC6', tinta3='#8C9AA6',
                   tinte='#FF7AB0', tinteRelleno='#C4166A', sobreTinte='#FFFFFF', tinteMarca='#E8508F',
                   tinteVelo='#3A1227', agua='#8AC0E8', aguaMarca='#5AA6DA', aguaVelo='#16303F',
                   oxido='#FF9A70', oxidoVelo='#3A1C10'),
}
PARES = [('tinta', 'fondo'), ('tinta', 'superficie'), ('tinta', 'hundido'),
         ('tinta2', 'fondo'), ('tinta2', 'superficie'), ('tinta2', 'hundido'),
         ('tinta3', 'fondo'), ('tinta3', 'superficie'), ('tinta3', 'hundido'),
         ('tinte', 'fondo'), ('tinte', 'superficie'), ('tinte', 'tinteVelo'), ('tinta', 'tinteVelo'),
         ('sobreTinte', 'tinteRelleno'), ('tinteRelleno', 'fondo'),
         ('agua', 'fondo'), ('agua', 'superficie'), ('agua', 'aguaVelo'), ('tinta', 'aguaVelo'),
         ('oxido', 'fondo'), ('oxido', 'superficie'), ('oxido', 'oxidoVelo'), ('tinta', 'oxidoVelo'),
         ('tinteMarca', 'superficie'), ('tinteMarca', 'fondo'),
         ('aguaMarca', 'superficie'), ('aguaMarca', 'fondo'),
         ('linea', 'fondo'), ('linea', 'superficie'), ('lineaSuave', 'superficie'), ('fondo', 'tinta')]

if __name__ == '__main__':
    for modo, p in PALETA.items():
        print(f'## {modo}')
        for a, b in PARES:
            r = contraste(p[a], p[b])
            nivel = 'AAA' if r >= 7 else 'AA' if r >= 4.5 else '3:1' if r >= 3 else 'decorativo'
            print(f'{a} {p[a]} sobre {b} {p[b]}: {r:.2f} {nivel}')

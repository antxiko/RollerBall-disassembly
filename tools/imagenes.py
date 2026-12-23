#!/usr/bin/env python3
"""Las imagenes fijas y las animaciones sueltas, dibujadas con las tablas de la ROM (tools/pantallas.py).

Uso: imagenes.py <carpeta>
"""
import os
import sys

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import formatos as F  # noqa: E402
from fisica import NUMERO  # noqa: E402
from pantallas import RGB, Mesa, Titulo, imagen, pinta  # noqa: E402
from vdp import Gif  # noqa: E402

M = Mesa().letreros()
AZUL = 4


def lienzo(w, h, c=AZUL):
    return np.full((h, w), c, dtype=np.uint8)


def mesa(sprites=True):
    """La mesa entera, 176 por 688 puntos, con sus sprites menos la bola."""
    t = M.tela()
    if sprites:
        for i, (y, x, p, c) in reversed(list(enumerate(F.adornos()))):
            if i not in (16, 17):
                M.sprite(t, x, y + 1, p // 4, c)
    return t[:, :176]


CLAVES = {"boton": (range(0x40, 0x48), 6), "goma": ((0x71, 0x74, 0x76, 0x17), 13), "diana": ((0x57, 0x58), 2),
          "premio": (range(0x26, 0x2F), 10)}


def choques():
    """El mapa de choques: gris, pared; de color, las casillas que dan premio."""
    d = np.unpackbits(np.frombuffer(F.solidos(), np.uint8).reshape(256, 8, 1), axis=2)
    n = np.frombuffer(bytes(M.s), np.uint8).reshape(96, 32)[:86, :22]
    tinta = np.full(256, 14, np.uint8)
    for v, c in CLAVES.values():
        tinta[list(v)] = c
    t = d[n] * tinta[n][:, :, None, None]
    return t.transpose(0, 2, 1, 3).reshape(688, 176)


def gif(ruta, telas, cuadros, escala=4):
    g = Gif()
    for t in telas:
        g.pon(imagen(t, escala), cuadros)
    g.guarda(ruta)


def main(d):
    d = d.rstrip("/") + "/"
    os.makedirs(d, exist_ok=True)
    imagen(Titulo().tela(), 2).save(d + "titulo.png")
    t = mesa()
    imagen(t).save(d + "mesa.png")
    q = choques()
    imagen(np.hstack([t, lienzo(8, 688, 1), q])).save(d + "choques.png")
    for p in range(4):
        imagen(t[160 * p:160 * p + 192 + (16 if p == 3 else 0)][:192], 2).save(d + "pantalla_%d.png" % (p + 1))
    q = np.zeros((16, 16), np.uint8)
    q[:] = np.arange(256).reshape(16, 16)
    imagen(pinta(q, M.dib, M.col), 4).save(d + "casillas.png")
    t = lienzo(11 * 18, 6 * 18, 1)
    for i in range(32):
        M.sprite(t, 18 * (i % 11) + 1, 18 * (i // 11) + 1, i, 15)
    imagen(t[:54], 4).save(d + "sprites.png")
    # las frutas
    v = []
    for k in range(3):
        c = F.B(0xA412 + 4 * k, 4)
        v += [pinta([list(c[:2]), list(c[2:])], M.dib, M.col), lienzo(8, 16)]
    imagen(np.hstack(v[:-1]), 5).save(d + "frutas.png")
    # un boton redondo, apagado y encendido
    v = []
    for s in (0xA24D, 0xA23E):
        v.append(pinta([list(c) for _, c in F.trozos(s)[0]], M.dib, M.col))
    imagen(np.hstack([v[0], lienzo(8, 24), v[1]]), 5).save(d + "boton.png")
    # los flippers: abajo, en medio y arriba (los dibujos 3, 1 y 2)
    v = []
    for n in (3, 1, 2):
        f = [np.zeros((4, 3), np.uint8) for _ in (0, 1)]
        for c in (0, 1):
            b = F.B(0xA1AA + 24 * c + 6 * n, 6)
            f[c][n & 1], f[c][(n & 1) + 1] = list(b[:3]), list(b[3:])
        v.append(np.hstack([f[0], np.zeros((4, 4), np.uint8), f[1], np.zeros((4, 1), np.uint8)]))
    imagen(pinta(np.hstack(v)[:3], M.dib, M.col), 3).save(d + "flippers.png")
    # los molinetes: cuatro dibujos cada uno
    for n, (i, color) in {"molinete_a": (0, 3), "molinete_b": (1, 15), "molinete_c": (3, 3)}.items():
        v = []
        for p in F.B(0xA2B8 + 4 * i, 4):
            t = lienzo(20, 20)
            M.sprite(t, 2, 2, p // 4, color)
            v.append(t)
        gif(d + n + ".gif", v, 5)
    # el muelle
    v = []
    for k in range(4):
        a = 0xA1FA + 6 * (3 - k)
        t = lienzo(20, 48, AZUL)
        for j in (2, 1, 0):
            y, p = F.B(a + 2 * j), F.B(a + 2 * j + 1)
            M.sprite(t, 2, y - 0x8F, p // 4, 14)
        v += [t]
    imagen(np.hstack(v), 4).save(d + "muelle.png")
    # las gomas, normales e hinchadas
    base, v = mesa(), []
    for g in range(8):
        s = [F.B(0xA314 + 8 * g + 4 * j, 4) for j in (0, 1)]
        p = (0, 0, 1, 1, 1, 2, 3, 3)[g]
        t = base[160 * p:160 * p + 192].copy()
        for y, x, dib, c in s:
            if y != 0xD1:
                M.sprite(t, x, y + 1, dib // 4, c)
        x0, y0 = min(b[1] for b in s if b[0] != 0xD1) - 12, min(b[0] for b in s if b[0] != 0xD1) - 8
        x0 = max(0, min(176 - 48, x0))
        v.append(np.vstack([base[160 * p + y0:160 * p + y0 + 48, x0:x0 + 48], lienzo(48, 4, 1), t[y0:y0 + 48, x0:x0 + 48]]))
        v.append(lienzo(4, 100, 1))
    imagen(np.hstack(v[:-1]), 2).save(d + "gomas.png")
    # la bola y los veinte puntos de su borde
    im = Image.new("RGB", (9 * 40 + 1, 9 * 40 + 1), tuple(int(c) for c in RGB[AZUL]))
    dr = ImageDraw.Draw(im)
    for (f, c), n in NUMERO.items():
        dr.rectangle((40 * c, 40 * f, 40 * c + 39, 40 * f + 39), fill=(204, 204, 204), outline=(0, 0, 0))
        dr.text((40 * c + 20, 40 * f + 20), str(n), fill=(0, 0, 0), anchor="mm", font_size=18)
    im.save(d + "bola.png")
    print("imagenes en", d)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "docs/imagenes")

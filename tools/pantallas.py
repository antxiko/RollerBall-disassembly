#!/usr/bin/env python3
"""Las pantallas de Roller Ball, montadas con las tablas de la ROM y en el mismo orden que el cartucho: la mesa (0xA002) y el
titulo (0x99D9). tests/test_juego.py las compara con la VRAM del cartucho ejecutado."""
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import formatos as F  # noqa: E402
from vdp import PALETA  # noqa: E402

RGB = np.array(PALETA, dtype=np.uint8)


def pinta(nombres, dib, col):
    """Una tabla de casillas, en puntos de color."""
    n = np.asarray(nombres, dtype=np.uint8)
    d = np.unpackbits(np.frombuffer(dib, np.uint8).reshape(256, 8, 1), axis=2)
    c = np.frombuffer(col, np.uint8).reshape(256, 8, 1)
    q = np.where(d, c >> 4, c & 15)
    return q[n].transpose(0, 2, 1, 3).reshape(n.shape[0] * 8, n.shape[1] * 8)


class Mesa:
    """v: lo que se ve; s: el mapa de los choques. Las dos, 96 filas de 32 casillas."""
    def __init__(self):
        self.dib, self.col, self.spr = F.dibujos(), F.colores()[0], F.sprites()
        self.v = F.mesa_pelada()[0]
        for i in range(7):                                             # los siete botones redondos, apagados (0x9309)
            self.pon(0xA24D, F.W(0x8B62 + 2 * i) - 0xD657)
        for t, d in ((0xA538, 0x014), (0xA54B, 0x814), (0xA557, 0x9D4)):
            self.pon(t, d)
        self.s = bytearray(self.v)                                      # 0xA104: hasta aqui, tambien choca
        for c, d in F.clave():
            if 0xD657 <= d < 0xD657 + 0xC00:
                self.s[d - 0xD657] = c

    def pon(self, t, d):
        for o, c in (F.trozos(t)[0] if isinstance(t, int) else t):
            self.v[d + o:d + o + len(c)] = c

    def mapa(self, t, d):
        """0x9BB0: como `pon`, con el sitio en el mapa de choques."""
        self.pon(t, d - 0xD657)

    def dos_cifras(self, n, d):
        """0x9C90: n (de 0 a 99), en cifras de dos casillas de alto; el cero de delante no sale."""
        for k, c in enumerate((n // 10 or 11, n % 10)):
            self.v[d + k + 32], self.v[d + k] = F.B(0xA55B + 2 * c, 2)

    def letreros(self, hoyo=0, diana=1, frutas=(0, 1, 2)):
        """0xA10F-0xA178: lo que se pinta encima y ya no choca. hoyo: 0-7; diana: los miles; frutas: las tres ventanas."""
        self.pon(0xA518, 0x2C5)
        self.pon(0xA2A8, 0x649)
        self.pon(0xA39A, 0x168)
        self.dos_cifras(int("%x" % F.B(0xA392 + hoyo)), 0x189)
        self.pon(0xA3C7, 0x686)
        if diana != 1:
            self.dos_cifras(diana, 0x6A7)
        for i, d in enumerate((0x407, 0x40A, 0x40D)):
            q = F.B(0xA412 + 4 * frutas[i], 4)
            self.pon([(0, q[:2]), (32, q[2:])], d)
        self.pon(0xA573, 0x926)
        for c in (0, 1):
            self.flipper(c, 3)
        self.pon(0xA269, 0x0A3)                                         # A, B y C de arriba, apagadas
        self.mapa(0xA357, 0xD729)                                       # el hoyo, cerrado
        self.s[0xD729 - 0xD657] = 0xAA
        self.dianas()
        self.pon(0xA27F, 0x60B)
        self.pon(0xA290, 0x9A2)
        self.pon(0xA30E, 0x7E2)
        d = 0xE009 - 0xD657                                             # el desvio de la derecha, cerrado: solo choca
        self.s[d:d + 2], self.s[d + 32:d + 34] = b"\x2F\x00", b"\x85\x00"
        return self

    def dianas(self, grupos=range(5)):
        """0x9732: los cinco grupos, en pie."""
        for g in grupos:
            a = 0xA35A + 7 * g
            self.mapa(F.W(a + 5), F.W(a + 3))
            for k in range(F.B(a + 1)):
                self.s[F.W(a + 3) - 0xD657 + k * F.B(a + 2)] = F.B(a)

    def flipper(self, c, n):
        """0x90E2: el dibujo n (3, abajo) del flipper c (0, izquierdo), en las cuatro pantallas."""
        q = F.B(0xA1AA + 24 * c + 6 * n, 6)
        for p in range(4):
            d = F.W(0xA1DA + 8 * c + 2 * p) + F.W(0xA1EA + 2 * p) - F.MESA + (32 if n & 1 else 0)
            self.v[d:d + 3], self.v[d + 32:d + 35] = q[:3], q[3:]

    def tela(self, filas=(0, 86)):
        return pinta(np.frombuffer(bytes(self.v), np.uint8).reshape(96, 32)[filas[0]:filas[1]], self.dib, self.col).copy()

    def sprite(self, t, x, y, p, color):
        """Un sprite de 16x16 (p: dibujo de 0 a 63) encima de t."""
        if not color & 15:
            return
        s = self.spr[32 * p:32 * p + 32]
        for j in range(16):
            for i in range(16):
                if s[j + (16 if i > 7 else 0)] >> (7 - i % 8) & 1 and 0 <= y + j < t.shape[0] and 0 <= x + i < t.shape[1]:
                    t[y + j, x + i] = color & 15


class Titulo:
    """0x99D9, 0x8FC6 y 0x8FF6: el titulo, encima de los dibujos de la mesa."""
    def __init__(self, creditos=True, nivel=0):
        self.dib = [bytearray(F.dibujos()) for _ in range(3)]
        a = 0xB9B3
        while F.B(a):
            for t in self.dib:
                t[F.B(a):F.B(a) + 8] = F.B(a + 1, 8)
            a += 9
        r = F.descomprime(0xBA17, 0x21C, True)
        for t in self.dib[:2]:
            t[0x100:0x100 + len(r)] = r
        c = bytes([0xE0]) * 0x100 + bytes([0x90]) * 0x210 + F.B(0xA437, 8) * 14
        self.col = [bytearray(c + F.colores()[0][len(c):]) for _ in range(3)]
        self.n = bytearray(768)
        self.pon(0xBC33, 5)
        self.pon(0xBCEF, 0x2E6)
        if creditos:
            self.col[1][8:8 + 27 * 8] = F.B(0xA430, 8) * 27
            self.pon(0xBD05, 0x184)
        else:
            self.pon(0xBD8F, 0x1C5)
            self.pon(0xA443 + F.B(0xA43F + nivel), 0x195)

    def pon(self, t, d):
        for o, c in F.trozos(t)[0]:
            self.n[d + o:d + o + len(c)] = c

    def tela(self):
        n = np.frombuffer(bytes(self.n), np.uint8).reshape(3, 8, 32)
        return np.vstack([pinta(n[k], bytes(self.dib[k]), bytes(self.col[k])) for k in range(3)])


def imagen(t, escala=1):
    im = Image.fromarray(RGB[np.asarray(t)])
    return im.resize((im.width * escala, im.height * escala), Image.NEAREST) if escala > 1 else im

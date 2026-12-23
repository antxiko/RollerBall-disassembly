#!/usr/bin/env python3
"""Lo que se cuenta del juego, contra el cartucho ejecutado en tools/cartucho_run.py. Hace falta una BIOS de MSX1 con su
BASIC (32 KB)."""
import collections
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "tools"))
import numpy as np  # noqa: E402

import formatos as F  # noqa: E402
import imagenes as I  # noqa: E402
import vdp  # noqa: E402
from cartucho_run import bios  # noqa: E402
from escenas import BOTONES, FRUTAS, en_la_mesa, llama, reloj, tira  # noqa: E402
from fisica import Paso  # noqa: E402
from pantallas import Mesa, Titulo  # noqa: E402
from partida import Partida, signo  # noqa: E402

if not bios():
    raise RuntimeError("hace falta la ROM de una BIOS de MSX1 con su BASIC: ponla en la variable MSX_BIOS")


def distintos(a, b):
    return sum(x != y for x, y in zip(a, b))


def tela(g, con_sprites=True):
    return np.array(vdp.tela(bytes(g.vdp.vram), bytes(g.vdp.regs), con_sprites))


def suena(g, cuadros):
    """Cuantas veces se sube el volumen de una voz en esos cuadros."""
    n = 0
    for _ in range(cuadros):
        g.un_cuadro()
        n += sum(1 for r, v in g.psg_escr if r in (8, 9, 10) and v)
    return n


class Pantallas(unittest.TestCase):
    def test_titulo_y_menu(self):
        """Punto a punto. El color 0 es el fondo, que en el titulo es negro."""
        g = Partida(empieza=False)
        g.cuadros(5)
        q = lambda t: np.where(t == 0, 1, t)                           # noqa: E731
        self.assertEqual(int((q(Titulo().tela()) != q(tela(g, False))).sum()), 0)
        g.al_menu()
        for nivel in range(4):
            self.assertEqual(int((q(Titulo(False, nivel).tela()) != q(tela(g, False))).sum()), 0)
            g.toca("der")

    def test_la_mesa(self):
        g = en_la_mesa()
        g.cuadros(2)
        m, v, G = g.mem, g.vdp.vram, Mesa().letreros()
        for t in range(3):
            self.assertEqual(distintos(v[0x800 * t:0x800 * t + 0x800], G.dib), 0)
            self.assertEqual(distintos(v[0x2000 + 0x800 * t:0x2800 + 0x800 * t], G.col), 0)
        self.assertEqual(distintos(v[0x3800:0x3C00], G.spr), 0)
        self.assertEqual(distintos(m[0xCE57:0xD657], F.solidos()), 0)
        self.assertEqual(distintos(m[0xE3AB:0xE3AB + 86 * 32], G.v), 0)
        self.assertEqual(distintos(m[0xD657:0xD657 + 86 * 32], G.s), 0)
        # las cuatro pantallas de la web, contra lo que se ve, con la bola en el carril
        base = I.mesa()
        for p in range(4):
            g.pon_bola(171, 150 if p < 3 else 60, 0, 0, p)
            g.cuadros(2)
            alto = min(192, 688 - 160 * p)
            a, b = base[160 * p:160 * p + alto, 8:164], tela(g)[:alto, 8:164]
            self.assertEqual(int((np.maximum(a, 1) != np.maximum(b, 1)).sum()), 0, p)   # el 0 es el fondo, negro como el 1


class Fisica(unittest.TestCase):
    def compara(self, nivel, pasos, fuerza):
        """Cada paso de la bola en una partida jugada con las teclas, contra tools/fisica.py."""
        g = Partida(nivel=nivel)
        g.lanza(fuerza)
        n, c = 0, collections.Counter()
        while n < pasos:
            while g.pc != 0x809C:
                g.hasta_pc(0x809C, 0x9164, 0x8030)
                if g.pc == 0x9164:
                    g.lanza(fuerza)
                elif g.pc == 0x8030:
                    g.pulsa(*g.flippers())
                    g.paso()
            m, azar = bytes(g.mem), []
            g.paso()
            while True:
                g.hasta_pc(0x80FE, 0x8589, 0x9164)
                if g.pc != 0x8589:
                    break
                azar.append(g.a & 31)
                g.paso()
            if g.pc == 0x9164:
                continue
            p, z = Paso(m, azar).da(), g.mem
            n += 1
            self.assertEqual((p.x, p.y, p.vx, p.vy), (z[0xE263] | z[0xE264] << 8, z[0xE265] | z[0xE266] << 8, signo(z[0xE267]),
                                                      signo(z[0xE269])), (n, m[0xE264], m[0xE266]))
            c["mal leida"] += bool(p.fallos)
            c["otra tabla"] += p.fuera_de_tabla > 0
            c["choques"] += len(p.tocadas)
        return c

    def test_novice(self):
        c = self.compara(0, 4000, 33)
        self.assertEqual((c["mal leida"], c["otra tabla"]), (47, 6))      # las cifras de LA-FISICA
        self.assertGreater(c["choques"], 50)

    def test_expert(self):
        self.assertGreater(self.compara(2, 3000, 25)["choques"], 25)

    def test_cuanto_hay_que_apretar(self):
        """20 cuadros: la bola vuelve al muelle. 25: llega arriba y entra en la mesa."""
        for cuadros, llega in ((20, False), (25, True)):
            g = Partida()
            g.lanza(cuadros)
            for _ in range(600):
                g.un_cuadro()
                if g.en_muelle or g.pantalla() == 0 and g.bola()[0] < 150:
                    break
            self.assertEqual(not g.en_muelle, llega)

    def test_pasos_por_cuadro(self):
        g = en_la_mesa()
        for nivel, pasos in enumerate((3, 4, 5, 7)):
            g.mem[0xE270] = nivel
            g.hasta_pc(0x8030)
            n = 0
            g.paso()
            while g.pc != 0x804A:
                n += g.pc == 0x8086
                g.hasta_pc(0x8086, 0x804A) if g.pc not in (0x8086, 0x804A) else g.paso()
            self.assertEqual(n, pasos)


class Premios(unittest.TestCase):
    def test_puntos(self):
        g = en_la_mesa()
        for i, b in enumerate(BOTONES):
            p = g.puntos()
            self.assertTrue(tira(g, *b, 60, lambda g, i=i: reloj(g, i)))
            self.assertEqual(g.puntos() - p, 1000)
        # pasado el millon de decenas, da la vuelta
        g.mem[0xE29A:0xE29D] = bytes([0x50, 0x99, 0x99])
        self.assertEqual(g.puntos(), 9999500)
        self.assertTrue(tira(g, *BOTONES[0], 60, lambda g: reloj(g, 0)))
        self.assertEqual(g.puntos(), 500)

    def test_frutas(self):
        """Las tres iguales: 10.000 y el multiplicador; 5.000 y todo hacia arriba; nada y todo hacia abajo."""
        g = en_la_mesa()
        m = g.mem
        for fruta, premio, paso, hoyo in ((1, 5000, 0x8D, 0x88), (2, 0, 0x3F, 0x2A), (0, 10000, 0x3F, 0x2A)):
            g.pon_bola(171, 90, 0, -10, 1)
            m[0xE2FA:0xE2FE] = bytes(4)
            for i in range(3):
                m[0xE33E + 8 * i] = fruta
            mult, p = m[0xE2AD], g.puntos()
            m[0xE33B], m[0xE33C], m[0xE2FA] = 0, 1, 1                    # a la primera le falta una vuelta de reloj
            g.cuadros(3)
            self.assertEqual((g.puntos() - p, m[0xE2AD] - mult), (premio, 1 if fruta == 0 else 0))
            if fruta:
                self.assertEqual((m[0xE31B], m[0xE31F], m[0xE32F]), (0xFF, paso, hoyo))
            else:
                self.assertEqual(m[0xE31B], 0)                          # las campanas quitan el paso hacia abajo

    def test_bono(self):
        g = en_la_mesa()
        g.mem[0xE2AC], g.mem[0xE2AD] = 0x12, 3
        llama(g, 0x9D04)
        self.assertEqual(g.puntos(), 36000)

    def test_una_fruta_por_diana(self):
        g = en_la_mesa()
        for i, b in enumerate(FRUTAS):
            self.assertTrue(tira(g, *b, 60, lambda g, i=i: reloj(g, 14 + i)))


class Secretos(unittest.TestCase):
    def en_ram(self, arreglado):
        """El cartucho copiado a RAM. arreglado: sin las dos ordenes de la trampa."""
        g = Partida(empieza=False)

        def escribe(d, v):
            if d & 0xFFFF >= 0x8000:
                g.mem[d & 0xFFFF] = v & 0xFF
        g._escribir = escribe
        if arreglado:
            for a in (0xA5B5, 0xA5E2):
                g.mem[a:a + 2] = b"\x00\xEE"                            # que escriban en EE00
        g.al_menu()
        g.empieza()
        g.cuadros(30)
        return g

    def test_copia_en_ram(self):
        g = self.en_ram(False)
        self.assertEqual((g.mem[0x9B1D], g.mem[0x9BA5], g.mem[0xE26E]), (0xFE, 0x18, 0))
        self.assertEqual((F.B(0x9B1D), F.B(0x9BA5)), (0x28, 0x20))
        v = set()                                                      # sin tocar nada, los flippers se mueven solos
        for _ in range(400):
            g.un_cuadro()
            v.add(g.mem[0xE28B] > 0)
        self.assertEqual(v, {False, True})

    def test_copia_arreglada(self):
        g = self.en_ram(True)
        self.assertEqual((g.mem[0x9B1D], g.mem[0x9BA5], g.mem[0xE26E]), (0x28, 0x20, 0xFF))

    def test_caps_calla_la_demostracion(self):
        g = Partida(empieza=False)
        g.hasta_pc(0x8030, tope=1500)
        self.assertGreater(suena(g, 500), 0)
        g.toca("caps")
        self.assertNotEqual(g.mem[0xFCAB], 0)
        g.cuadros(120)
        self.assertEqual(suena(g, 500), 0)

    def test_stop_para_el_juego(self):
        g = en_la_mesa()
        g.pon_bola(88, 100, 20, -30, 3)                                # en movimiento
        g.cuadros(5)
        g.toca("stop")
        b = g.bola()
        g.cuadros(120)
        self.assertEqual(g.bola(), b)
        g.toca("stop")
        g.cuadros(20)
        self.assertNotEqual(g.bola(), b)


class Tablas(unittest.TestCase):
    def test_las_casillas_con_premio_estan_en_sus_tablas(self):
        """Los bucles que las buscan (0x84D1, 0x84FE, 0x8528) no tienen final: si faltara una, se colgaria."""
        s = Mesa().letreros().s
        t = {"goma": {F.W(0x8B70 + 3 * i) for i in range(18)}, "diana": {F.W(0x8BA6 + 3 * i) for i in range(15)},
             "boton": {F.W(0x8B62 + 2 * i) for i in range(7)}}
        lejos = F.B(0x8B5A, 8)
        v = {k: set() for k in t}
        for i, c in enumerate(s):
            if c in (0x71, 0x74, 0x76, 0x17):
                v["goma"].add(0xD657 + i)
            elif c in (0x57, 0x58):
                v["diana"].add(0xD657 + i)
            elif 0x40 <= c < 0x48:
                v["boton"].add(0xD657 + i - lejos[c - 0x40])
        self.assertEqual(v, t)


if __name__ == "__main__":
    unittest.main()

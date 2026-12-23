#!/usr/bin/env python3
"""Partidas jugadas con las teclas. Las direcciones, del listado:

  0x8FE4   el titulo espera un boton 900 cuadros; con el espacio se juega con el teclado (E27F = 0)
  0x900A   el menu: arriba y abajo, jugadores (E26F); izquierda y derecha, nivel (E270); un boton empieza
  0x9170   el muelle: el mando derecho apretado hasta 31 cuadros; al soltarlo sale la bola
  0x9B18   los flippers: ESC o TAB, el izquierdo; BS, SELECT o RETURN, el derecho
  0x99BC   STOP para el juego, y otra vez STOP lo sigue
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from cartucho_run import CICLOS_CUADRO, Cartucho  # noqa: E402
import formatos as F  # noqa: E402

NIVELES = "novice average expert pro".split()


def signo(v):
    return v - 256 if v > 127 else v


class Partida(Cartucho):
    def __init__(self, jugadores=1, nivel=0, empieza=True, cada=None):
        super().__init__()
        self.cada, self.en_muelle = None, False
        self.hasta_pc(0x8FE4)
        self.cada = cada
        if empieza:
            self.al_menu()
            self.elige(jugadores, nivel)
            self.empieza()

    def paso(self):
        if self.pc == 0x9164:
            self.en_muelle = True
        elif self.pc == 0x9189:
            self.en_muelle = False
        super().paso()

    def un_cuadro(self):
        super().un_cuadro()
        if getattr(self, "cada", None):
            self.cada(self)

    def hasta(self, cond, tope=20000):
        while not cond():
            self.un_cuadro()
            tope -= 1
            assert tope, "no llega: pc %04X" % self.pc

    def hasta_pc(self, *pcs, tope=20000):
        """Hasta que el programa pasa por una de esas direcciones; se queda ahi, a mitad de cuadro."""
        n = self.cuadro
        while self.pc not in pcs:
            if self.ciclos >= CICLOS_CUADRO:
                self.ciclos -= CICLOS_CUADRO
                self.cuadro += 1
                self.pend = True
                if self.cada:
                    self.cada(self)
                self.psg_escr = []
            if self.pend and self.puede():
                self.pend = False
                self.interrumpe()
            self.paso()
            assert self.cuadro - n < tope, "no pasa por %s: pc %04X" % (" ".join("%04X" % p for p in pcs), self.pc)

    def toca(self, *t):
        self.pulsa(*t)
        self.cuadros(3)
        self.pulsa()
        self.cuadros(6)

    def al_menu(self):
        self.cuadros(4)
        self.pulsa("espacio")
        self.hasta_pc(0x900A)
        self.pulsa()
        self.cuadros(4)

    def elige(self, jugadores, nivel):
        if jugadores == 2:
            self.toca("abajo")
        while self.mem[0xE270] < nivel:
            self.toca("der")

    def empieza(self):
        self.pulsa("espacio")
        self.hasta_pc(0x8030)
        self.pulsa()

    # --- la bola
    def bola(self):
        """Columna, alto y las dos velocidades."""
        m = self.mem
        return m[0xE264], m[0xE266], signo(m[0xE267]), signo(m[0xE269])

    def pantalla(self):
        return self.mem[0xCC8B]

    def pon_bola(self, x, y, vx, vy, pantalla=None):
        """Cambia la memoria: la bola, en otro sitio. Solo al principio de un cuadro (0x8030)."""
        self.hasta_pc(0x8030)
        m = self.mem
        if pantalla is not None and pantalla != m[0xCC8B]:
            m[0xCC8B], m[0xE26B] = pantalla, 20 * pantalla
            self._push(self.pc)                                        # como un call 9264 y otro 9243
            self._push(0x9243)
            self.pc = 0x9264
            f = pantalla * 20
            m[0xE38B] = m[0xE38D] = f
            self.hasta_pc(0x8030)
        m[0xE263], m[0xE264], m[0xE265], m[0xE266] = 0, x, 0, y
        m[0xCC8E] = m[0xCC8F] = m[0xCCA0] = m[0xCC8D] = m[0xCCAD] = 0
        m[0xE267], m[0xE269] = vx & 0xFF, vy & 0xFF

    def puntos(self, jugador=0):
        a = 0xE29A + 3 * jugador
        return int("%02x%02x%02x0" % (self.mem[a + 2], self.mem[a + 1], self.mem[a]))

    def lanza(self, cuadros=40):
        """Espera a que la bola este en el muelle, lo aprieta esos cuadros y lo suelta."""
        if not self.en_muelle:
            self.hasta_pc(0x9164)
        self.cuadros(20)
        self.pulsa("return")
        self.cuadros(cuadros)
        self.pulsa()
        self.hasta_pc(0x91B1)

    def flippers(self):
        """Las teclas que tocan: cada flipper sube cuando la bola esta encima de su pala y cae (0x88A8)."""
        x, y, vx, vy = self.bola()
        t = []
        s = self.pantalla()
        ei, ed = F.B(0x8C26 + 6 * s, 6), F.B(0x8C3E + 6 * s, 6)
        ojo = y + max(vy, 0) * 9 // 64 * self.por_cuadro()
        if y > ei[1] - 12 and vy > -10:
            if ei[0] - 4 <= x <= ei[0] + 26 and ojo >= ei[4] - 2 + (x - ei[0]) // 3:
                t.append("esc")
            if ed[0] - 26 <= x <= ed[0] + 4 and ojo >= ed[4] - 2 + (ed[0] - x) // 3:
                t.append("return")
        return t

    def por_cuadro(self):
        return (3, 4, 5, 7)[self.mem[0xE270]]

    def juega(self, cuadros, fin=None, fuerza=33):
        """Juega con las teclas. Si la bola esta en el muelle, la lanza."""
        n = self.cuadro + cuadros
        while self.cuadro < n and not (fin and fin(self)):
            if self.en_muelle:
                self.lanza(fuerza)
            self.pulsa(*self.flippers())
            self.un_cuadro()
        self.pulsa()

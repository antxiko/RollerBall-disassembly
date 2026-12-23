#!/usr/bin/env python3
"""Roller Ball ejecutado entero en un Z80 escrito en Python (tools/z80run.py), con los ciclos de tools/ciclos.py.

La ROM son 16 KB en 0x8000-0xBFFF. Se arranca como un MSX de verdad, desde la direccion 0, con los 32 KB de una BIOS de MSX1
(variable MSX_BIOS, o la de la carpeta de abajo): ella encuentra el cartucho y salta a su INIT. Un paso son una instruccion y
sus ciclos; un cuadro, 262 lineas de 228 ciclos (59.736, 60 Hz) y una interrupcion.
"""
import os
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.dirname(AQUI)
sys.path.insert(0, AQUI)
from bios import Msx  # noqa: E402
from ciclos import ciclos  # noqa: E402

CICLOS_CUADRO = 228 * 262
TECLA = {"espacio": (8, 0), "izq": (8, 4), "arriba": (8, 5), "abajo": (8, 6), "der": (8, 7), "caps": (6, 3), "esc": (7, 2),
         "tab": (7, 3), "stop": (7, 4), "bs": (7, 5), "select": (7, 6), "return": (7, 7)}


def bios():
    """Los 32 KB de una BIOS de MSX1 con su BASIC, o None."""
    sony = "FERPECT/FERPECT MSX1/MSX MSX - Firmware/Sony HB-201P BASIC BIOS (1984)(Sony)(JP).rom"
    # bajo make, "~" puede ser otra carpeta: se busca tambien tres por encima del proyecto
    for r in (os.environ.get("MSX_BIOS"), os.path.join(os.path.expanduser("~/Documents"), sony),
              os.path.join(RAIZ, "..", "..", "..", sony)):
        if r and os.path.exists(r):
            with open(r, "rb") as f:
                return f.read()[:0x8000]
    return None


class Cartucho(Msx):
    def __init__(self):
        with open(os.path.join(RAIZ, 'rollerball.rom'), 'rb') as f:
            super().__init__(f.read(), 0x8000)
        b = bios()
        assert b, "hace falta la ROM de una BIOS de MSX1 con su BASIC (variable MSX_BIOS)"
        self.mem[:0x8000] = b
        with open(os.path.join(RAIZ, 'rollerball.rom'), 'rb') as f:
            self.mem[0x8000:0xC000] = f.read()
        self.iff = False
        self.pend = False
        self.ciclos = self.total = 0
        self.cuadro = 0
        self.mandos = [0xFF, 0xFF]                                     # bits 0-3 arriba, abajo, izquierda, derecha; 4, boton
        self.ejecutado = set()
        self.psg_escr = []                                             # lo escrito en el PSG en este cuadro
        self.estado = 0
        self.ranuras = 0
        self._psg_reg = 0
        maq, escribe, lee = self.maq, self.maq.escribe, self.maq.lee

        def sale(p, v):
            p &= 0xFF
            if p == 0xA8:
                self.ranuras = v
            elif p == 0xA0:
                self._psg_reg = v & 15
            elif p == 0xA1 and self._psg_reg < 14:
                self.psg_escr.append((self._psg_reg, v))
            escribe(p, v)

        def entra(p):
            p &= 0xFF
            if p == 0x99:
                self.vdp.medio = None
                v, self.estado = self.estado, 0
                return v
            if p == 0xA8:
                return self.ranuras
            if p == 0xAA:
                return maq.fila
            if p == 0xA2 and self._psg_reg == 14:
                return self.mandos[1 if maq.psg[15] & 0x40 else 0]
            return lee(p)
        maq.escribe, maq.lee = sale, entra
        self.pc = 0                                                    # como al encender

    def _escribir(self, d, v):
        d &= 0xFFFF
        if d >= 0xC000:
            self.mem[d] = v & 0xFF

    def paso(self):
        pc = self.pc
        op = self.mem[pc]
        if op == 0xF3:
            self.iff = False
        elif op == 0xFB:
            self.iff = True
        if 0x8000 <= pc < 0xC000:
            self.ejecutado.add(pc)
        bc = self.bc
        self._una()
        if op == 0xED:                                                 # cada vuelta de ldir y otir son otros dos M1
            q = self.mem[(pc + 1) & 0xFFFF]
            if q in (0xB0, 0xB8):
                self.refresco = (self.refresco + 2 * (((bc - 1) & 0xFFFF))) & 0x7F
            elif q in (0xB3, 0xBB):
                self.refresco = (self.refresco + 2 * (((bc >> 8) - 1) & 0xFF)) & 0x7F
        self.ciclos += ciclos(self.mem, pc, self.pc, bc, self.bc)

    def interrumpe(self):
        self.iff = False
        self.refresco = (self.refresco + 1) & 0x7F
        self.estado = 0x80
        if self.mem[self.pc] == 0x76:                                  # sale del halt
            self.pc = (self.pc + 1) & 0xFFFF
        self._push(self.pc)
        self.pc = 0x0038

    def puede(self):
        """Con la interrupcion del VDP abierta (R#1, bit 5), y no en la instruccion que sigue a un `ei`."""
        return self.iff and self.vdp.regs[1] & 0x20 and self.mem[(self.pc - 1) & 0xFFFF] != 0xFB

    def un_cuadro(self):
        self.psg_escr = []
        while self.ciclos < CICLOS_CUADRO:
            if self.pend and self.puede():                             # el aviso espera a que lo dejen entrar
                self.pend = False
                self.interrumpe()
            self.paso()
        self.ciclos -= CICLOS_CUADRO
        self.cuadro += 1
        self.pend = True

    def cuadros(self, n, cada=None):
        for _ in range(n):
            self.un_cuadro()
            if cada:
                cada(self)

    def pulsa(self, *teclas):
        self.maq.teclado[:] = bytes([0xFF]) * 12
        for t in teclas:
            f, b = TECLA[t]
            self.maq.teclado[f] &= ~(1 << b) & 0xFF

    def foto(self, escala=1):
        import vdp
        return vdp.imagen(bytes(self.vdp.vram), bytes(self.vdp.regs), escala)


if __name__ == "__main__":
    g = Cartucho()
    n = int(sys.argv[1]) if len(sys.argv) > 1 else 60
    g.cuadros(n)
    g.foto(2).save(sys.argv[2] if len(sys.argv) > 2 else "work/cuadro.png")
    print("cuadro", g.cuadro, "pc %04X" % g.pc, "regs", bytes(g.vdp.regs).hex(" "))

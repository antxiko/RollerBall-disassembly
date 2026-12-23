#!/usr/bin/env python3
"""Los sonidos de Roller Ball, sacados ejecutando su propio motor: se piden con `suena` (0xA65D) y se llama a `toca` (0xA710) sesenta
veces por segundo. Lo que escribe en el PSG va a tools/psg_sintesis.py.

Uso: sonidos.py <carpeta_mp3>
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

# numero, nombre, y para los que no acaban solos o miran a EEB2: cuadros que se graban, y lo que vale EEB2
SONIDOS = [(3, "pasillo_1"), (11, "pasillo_2"), (16, "boton_1"), (6, "golpe"), (12, "goma_2"), (18, "diana_1"), (13, "diana_2"),
           (26, "premio_1"), (14, "premio_2"), (2, "molinete_1", 120, 8), (27, "molinete_2", 120, 8), (10, "flipper"), (4, "muelle"),
           (28, "gira_fruta", 180), (8, "campana"), (7, "cereza"), (21, "berenjena"), (5, "campanas"), (9, "cerezas"), (25, "berenjenas"),
           (1, "lanza"), (24, "tira_abajo"), (19, "abre_puerta"), (20, "anilla"), (17, "cuatro_dianas"), (15, "aviso", 180),
           (22, "canal"), (23, "curva"), (29, "bono", 240, 12), (30, "bola_mas"), (32, "game_over")]
MAQUINA = []


def captura(n, cuadros=None, eeb2=0):
    """(las escrituras al PSG de cada cuadro, si ha acabado solo)."""
    from partida import Partida
    if not MAQUINA:
        MAQUINA.append(Partida(empieza=False))
    g = MAQUINA[0]
    g.vdp.regs[1] &= 0xDF                                              # sin interrupciones: el motor se llama a mano

    def llama(d, a=0, c=0):
        g.iff, g.pend = False, False
        g.sp = 0xF300
        g._push(0xFFF0)
        g.pc, g.a, g.c = d, a, c
        while g.pc != 0xFFF0:
            g.paso()
    llama(0xA64E)
    g.mem[0xE26E] = 0
    g.mem[0xEEB2] = eeb2
    llama(0xA65D, n, 13)                                                # C: lo que dura el del muelle, apretado del todo
    out = []
    while len(out) < (cuadros or 3000):
        g.psg_escr = []
        llama(0xA710)
        out.append(g.psg_escr)
        if not g.mem[0xEEB0]:
            return out, True
    return out, False


def mp3s(carpeta):
    import psg_sintesis as ps
    os.makedirs(carpeta, exist_ok=True)
    for n, nombre, *r in SONIDOS:
        c, solo = captura(n, *r)
        assert solo or r, nombre
        assert not ps.sonido_mudo(c), nombre
        ps.a_mp3(ps.sintetiza(c + [[(7, 0xBF)]] * 12, 60, {7: 0xB8}), os.path.join(carpeta, nombre + ".mp3"))
        print(n, nombre, len(c), "cuadros, %.2f s" % (len(c) / 60), "acaba" if solo else "sigue", flush=True)


if __name__ == "__main__":
    mp3s(sys.argv[1] if len(sys.argv) > 1 else "docs/audio")

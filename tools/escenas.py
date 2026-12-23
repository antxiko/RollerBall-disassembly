#!/usr/bin/env python3
"""Los GIF: el cartucho ejecutado y jugado con las teclas (tools/partida.py). En casi todas las escenas se cambia la memoria para
poner la bola delante de lo que se quiere ensenar; lo dice la descripcion de cada una, y tambien la web.

Uso: escenas.py <carpeta> [escena ...]
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from partida import Partida  # noqa: E402
from vdp import Gif  # noqa: E402


class Camara:
    """Un fotograma cada vez que cambia lo que se ve, con los cuadros que dura."""
    def __init__(self, caja=None, escala=1):
        self.v, self.clave, self.caja, self.escala = [], None, caja, escala

    def __call__(self, g):
        r, q = g.vdp.vram, g.vdp.regs
        c = bytes(r[0x1800:0x1B80]) + bytes(q)
        if c == self.clave:
            self.v[-1][1] += 1
        else:
            self.clave = c
            im = g.foto(1)
            if self.caja:
                im = im.crop(self.caja).resize([self.escala * (self.caja[k + 2] - self.caja[k]) for k in (0, 1)], 0)
            self.v.append([im, 1])

    def guarda(self, ruta):
        gf, resto = Gif(), 0
        for i, (im, n) in enumerate(self.v):                            # menos de tres cuadros se juntan con lo que sigue
            resto += n
            if resto >= 3 or i == len(self.v) - 1:
                gf.pon(im, resto)
                resto = 0
        gf.guarda(ruta)
        print(os.path.basename(ruta), len(gf), "fotogramas, %.1f s" % (sum(gf.durs) / 1000), flush=True)


def en_la_mesa(nivel=0, jugadores=1):
    """Una partida recien empezada, con la bola fuera del muelle."""
    g = Partida(nivel=nivel, jugadores=jugadores)
    g.hasta_pc(0x8030)
    return g


def llama(g, d, a=0):
    """Una rutina del cartucho, como con un call, entre dos cuadros."""
    g.hasta_pc(0x8030)
    g._push(0x8030)
    g.a, g.pc = a, d
    g.hasta_pc(0x8030)


def reloj(g, n):
    return g.mem[0xE2EC + n]


def tira(g, p, x, y, vx, vy, n=60, cond=None):
    """La bola en ese sitio (cambiando la memoria), y n cuadros, o hasta que se cumpla cond. Devuelve si se ha cumplido."""
    g.pon_bola(x, y, vx, vy, p)
    for _ in range(n):
        g.un_cuadro()
        if cond and cond(g):
            return True
    return not cond


# (pantalla, columna, alto, velocidad) para darle a cada cosa
BOTONES = [(0, 116, 90, 0, -40), (0, 52, 110, 0, -40), (1, 52, 88, 0, -40), (1, 124, 88, 0, -40), (2, 108, 22, 0, 10), (3, 84, 95, 0, -40),
           (3, 44, 100, 0, -40)]
GOMAS = [(0, 64, 96, -40, 40), (0, 112, 96, 40, 40), (1, 141, 60, 40, 30), (1, 45, 55, -40, 40), (1, 64, 96, -40, 40), (2, 84, 28, -40, 40),
         (3, 112, 112, 40, 40), (3, 64, 112, -40, 40)]
MOLINETES = [(0, 72, 20, 0, 40), (1, 87, 25, 0, 40), (2, 52, 45, 0, 40), (3, 144, 75, 0, 40)]
FRUTAS = [(1, 60, 22, -45, 0), (1, 38, 60, -20, -35), (1, 70, 92, -45, 0)]
DIANAS = {0: [(0, 140, 112, 0, -45), (0, 146, 92, 0, -45)], 1: [(2, 118, y, 45, 0) for y in (92, 100, 109)],
          2: [(2, x, 110, 0, -45) for x in (108, 116, 124)], 3: [(2, x, 110, 0, -45) for x in (68, 76, 84)],
          4: [(3, 100, y, 45, 0) for y in (68, 76, 84, 92)]}
ARRIBA = [(0, x, 20, 0, 25) for x in (27, 44, 59)]


def titulo(d):
    """El titulo y el menu: los cuatro niveles, y dos jugadores."""
    cam = Camara()
    g = Partida(empieza=False, cada=cam)
    g.cuadros(120)
    g.al_menu()
    for t in ("der", "der", "der", "abajo", "arriba"):
        g.cuadros(30)
        g.toca(t)
    g.cuadros(40)
    cam.guarda(d + "titulo.gif")


def demostracion(d):
    """Lo que hace solo si no se toca nada: los primeros 25 segundos."""
    g = Partida(empieza=False)
    g.hasta_pc(0x8030, tope=1500)
    g.cada = Camara()
    g.cuadros(1500)
    g.cada.guarda(d + "demostracion.gif")


def lanzamiento(d):
    """La bola llega al muelle, se aprieta el mando derecho y sale."""
    cam = Camara()
    g = Partida(cada=None)
    g.cada = cam
    g.lanza(45)
    g.juega(170)
    cam.guarda(d + "lanzamiento.gif")


def partida(d):
    """Una partida de verdad, solo con las teclas: nivel AVERAGE, 45 segundos desde que la bola llega arriba."""
    g = Partida(nivel=1)
    g.lanza(25)
    g.hasta(lambda: g.pantalla() == 0)
    g.cada = Camara()
    g.juega(2700)
    print("puntos", g.puntos(), "bolas", g.mem[0xE273])
    g.cada.guarda(d + "partida.gif")


def flippers(d):
    """Los dos flippers, con la bola parada en el carril."""
    g = en_la_mesa()
    g.pon_bola(171, 60, 0, -10, 3)
    g.cada = Camara((16, 104, 176, 184), 2)
    for t in ("esc", "return", "esc return"):
        g.pulsa(*t.split())
        g.cuadros(14)
        g.pulsa()
        g.cuadros(14)
    g.cada.guarda(d + "flippers.gif")


def cada_uno(nombre, sitios, reloj_de, caja_de=None, cola=45):
    """Un GIF por sitio: la bola, puesta delante, le da."""
    def f(d):
        g = en_la_mesa()
        for i, b in enumerate(sitios):
            n = reloj_de(i)
            g.mem[0xE2EC + n] = 0
            cam = Camara((0, 0, 176, 192), 1)
            g.pon_bola(b[1], b[2], b[3], b[4], b[0])
            g.cada = cam
            dado = False
            for _ in range(60):
                g.un_cuadro()
                if reloj(g, n):
                    dado = True
                    break
            assert dado, (nombre, i)
            g.cuadros(cola)
            g.cada = None
            cam.guarda(d + "%s_%d.gif" % (nombre, i + 1))
    f.__doc__ = "%s: la bola, puesta delante, y lo que pasa." % nombre
    return f


def letras_arriba(d):
    """A, B y C de la pantalla 1, tres bolas seguidas: parpadean y sube el valor del hoyo."""
    g = en_la_mesa()
    g.pon_bola(27, 22, 0, 0, 0)
    g.cada = Camara((0, 0, 176, 192))
    for b in ARRIBA:
        assert tira(g, *b, 40)
    g.cuadros(60)
    assert g.mem[0xE284] == 1
    g.cada.guarda(d + "letras_arriba.gif")


def letras_abajo(d):
    """B, A y C de la pantalla 4, y el multiplicador, que sube."""
    g = en_la_mesa()
    g.pon_bola(20, 112, 0, 0, 3)
    g.cada = Camara()
    for x, y in ((20, 118), (36, 126), (156, 118)):
        tira(g, 3, x, y, 0, 20, 24)
    g.pon_bola(171, 60, 0, -10, 3)
    g.cuadros(70)
    assert g.mem[0xE2AD] == 2
    g.cada.guarda(d + "letras_abajo.gif")


def hoyo(d):
    """Las dos dianas del saliente abren el hoyo de la derecha; la bola entra, espera un segundo y sale con 1.000 puntos."""
    g = en_la_mesa()
    g.pon_bola(*DIANAS[0][0][1:3], 0, 0, 0)
    g.cada = Camara()
    for b in DIANAS[0]:
        a = g.mem[0xE28D]
        assert tira(g, *b, 60, lambda g: g.mem[0xE28D] != a)
        g.cuadros(20)
    assert g.mem[0xD729] == 0
    p = g.puntos()
    assert tira(g, 0, 154, 66, 0, -30, 60, lambda g: g.mem[0xCCAD])
    g.cuadros(130)
    print("hoyo", g.puntos() - p)
    g.cada.guarda(d + "hoyo.gif")


def extra(d):
    """El valor del hoyo puesto a mano en 30.000: con A, B y C sube a 50.000 y sale EXTRA; el hoyo da una bola mas."""
    g = en_la_mesa()
    g.mem[0xE284], g.mem[0xE280] = 6, 6
    g.pon_bola(59, 20, 0, 0, 0)
    llama(g, 0x9791, a=6)
    g.cada = Camara()
    b = g.mem[0xE273]
    tira(g, *ARRIBA[2], 60)
    assert g.mem[0xE285] == 1
    g.mem[0xD729] = 0
    tira(g, 0, 154, 66, 0, -30, 60, lambda g: g.mem[0xCCAD])
    g.cuadros(150)
    assert g.mem[0xE273] == b + 1
    g.cada.guarda(d + "extra.gif")


def premio(fruta):
    """Las tres ventanas, puestas a punto de pararse en la misma fruta; la ultima la mueve una diana."""
    def f(d):
        g = en_la_mesa()
        m = g.mem
        # cada tira desde la posicion que tiene detras esa fruta
        import formatos as F
        for i in range(3):
            t = F.W(0xA3DC + 8 * i)
            ks = [k for k in range(4) if F.B(t + k) == fruta]
            m[0xE33B + 8 * i + 2] = ks[0]
            m[0xE33B + 8 * i + 3] = fruta
            q = F.B(0xA412 + 4 * fruta, 4)
            m[0xE353 + 8 * i + 1:0xE353 + 8 * i + 3] = q[:2]
            m[0xE353 + 8 * i + 5:0xE353 + 8 * i + 7] = q[2:]
            for j in (0, 1):
                p = 0xE3AB + 0x407 + 3 * i + 32 * j
                m[p:p + 2] = q[2 * j:2 * j + 2]
        g.pon_bola(38, 60, 0, 0, 0)
        g.pon_bola(38, 60, 0, 0, 1)
        g.cada = Camara()
        assert tira(g, *FRUTAS[0], 60, lambda g: reloj(g, 14))
        m[0xE33C] = 8                                                  # con la de ahora, ocho: dos vueltas, y otra vez la misma
        g.pon_bola(171, 90, 0, -10, 1)
        p = g.puntos()
        g.hasta(lambda: reloj(g, 17), 300)
        print("fruta", fruta, "puntos", g.puntos() - p, "mult", m[0xE2AD], "paso", m[0xE31B], m[0xE31F], "hoyo izq", m[0xE32F])
        g.cuadros(60)
        g.cada.guarda(d + ("campanas", "cerezas", "berenjenas")[fruta] + ".gif")
    return f


def paso(sube):
    """El paso entre las pantallas 1 y 2, como lo dejan las cerezas (hacia arriba) o las berenjenas (hacia abajo)."""
    def f(d):
        g = en_la_mesa()
        g.pon_bola(88, 140, 0, 0, 0)
        g._push(g.pc)
        g.pc = 0x961B if sube else 0x9639                              # como si llamara el premio
        g.hasta_pc(0x8030)
        g.cada = Camara()
        assert tira(g, 0, 88, 150, 0, 30, 60, lambda g: g.mem[0xCCAD])
        g.cuadros(60)
        g.cuadros(70)
        print("paso", sube, g.bola(), g.pantalla(), g.mem[0xE31B])
        g.cada.guarda(d + ("paso_sube.gif" if sube else "paso_baja.gif"))
    return f


def hoyo_izquierda(d):
    """El hoyo de la izquierda de la pantalla 4 tira hacia abajo; se caen las cuatro dianas, y lanza hacia arriba por el canal."""
    g = en_la_mesa()
    g.pon_bola(28, 20, 0, 0, 3)
    g.cada = Camara()
    assert tira(g, 3, 28, 25, -12, 25, 60, lambda g: g.mem[0xCCAD])
    g.cuadros(90)
    for b in DIANAS[4]:
        a = g.mem[0xE291]
        assert tira(g, *b, 60, lambda g: g.mem[0xE291] != a)
        g.cuadros(6)
    assert g.mem[0xE32F] == 0x88
    assert tira(g, 3, 28, 25, -12, 25, 60, lambda g: g.mem[0xCCAD])
    g.cuadros(180)
    print("hoyo izq", g.pantalla(), g.bola())
    g.cada.guarda(d + "hoyo_izquierda.gif")


def desvio(d):
    """Una anilla abre la puerta de la derecha de la pantalla 4, y la bola que baja por la C vuelve al flipper."""
    g = en_la_mesa()
    g.pon_bola(140, 45, 0, 0, 3)
    g.cada = Camara((0, 0, 176, 192))
    assert tira(g, 3, 140, 45, 0, 20, 60, lambda g: g.mem[0xE286])
    g.cuadros(20)
    tira(g, 3, 156, 112, 0, 20, 120, lambda g: not g.mem[0xE286])
    print("desvio", g.bola(), g.mem[0xE286])
    g.cuadros(30)
    g.cada.guarda(d + "desvio.gif")


def grupo(k, nombre):
    """Las dianas de una letra, con la letra encendida: cada una da uno de bono."""
    def f(d):
        g = en_la_mesa()
        g.mem[0xE282] = 1 << (k - 1)
        g.pon_bola(*DIANAS[k][0][1:3], 0, 0, 2)
        g.cada = Camara()
        b0 = g.mem[0xE2AC]
        for b in DIANAS[k]:
            a = g.mem[0xE28D + k]
            assert tira(g, *b, 60, lambda g: g.mem[0xE28D + k] != a)
            g.cuadros(15)
        print(nombre, "bono", g.mem[0xE2AC] - b0, "dianas", g.mem[0xE28D + k])
        g.cada.guarda(d + nombre + ".gif")
    return f


def diana_1000(d):
    """La diana que paga cada vez mas: 1.000, 2.000 y 3.000."""
    g = en_la_mesa()
    g.pon_bola(65, 115, 0, 0, 2)
    g.cada = Camara()
    for i in range(3):
        a, p = g.mem[0xE28A], g.puntos()
        assert tira(g, 2, 65, 115, -35, -40, 60, lambda g: g.mem[0xE28A] != a)
        print("diana 1000:", g.puntos() - p)
        g.cuadros(25)
    g.cada.guarda(d + "diana_1000.gif")


def diana_300(d):
    """La diana verde de la derecha de la pantalla 1."""
    g = en_la_mesa()
    g.pon_bola(140, 95, 0, 0, 0)
    g.cada = Camara()
    assert tira(g, 0, 140, 95, 30, -25, 60, lambda g: reloj(g, 18))
    g.cuadros(40)
    g.cada.guarda(d + "diana_300.gif")


def bono(d):
    """Se pierde la bola con el bono puesto a mano en 12 por 3: 36.000 puntos."""
    g = en_la_mesa()
    g.mem[0xE2AC], g.mem[0xE2AD] = 0x12, 3
    g.pon_bola(88, 150, 0, 40, 3)
    llama(g, 0x9CD7, a=0x12)
    g.cada = Camara()
    p = g.puntos()
    g.hasta_pc(0xA002)
    print("bono", g.puntos() - p)
    g.cuadros(30)
    g.cada.guarda(d + "bono.gif")


def fin(d):
    """Dos jugadores, los dos en su ultima bola (puesto a mano): se pierden las dos, y GAME OVER."""
    g = en_la_mesa(jugadores=2)
    g.mem[0xE273] = g.mem[0xE274] = 1
    g.mem[0xE29B], g.mem[0xE29E] = 0x12, 0x34
    g.pon_bola(88, 150, 0, 40, 3)
    g.cada = Camara()
    g.hasta_pc(0xA002)
    g.hasta_pc(0x8030)
    g.pon_bola(88, 150, 0, 40, 3)
    g.hasta_pc(0x8017)
    print("record", g.mem[0xE2A0:0xE2A3].hex())
    g.cada.guarda(d + "game_over.gif")


ESCENAS = {"titulo": titulo, "demostracion": demostracion, "lanzamiento": lanzamiento, "partida": partida, "flippers": flippers,
           "botones": cada_uno("boton", BOTONES, lambda i: i), "gomas": cada_uno("goma", GOMAS, lambda i: 12),
           "molinetes": cada_uno("molinete", MOLINETES, lambda i: 8 + i, cola=100), "letras_arriba": letras_arriba,
           "letras_abajo": letras_abajo, "hoyo": hoyo, "extra": extra, "campanas": premio(0), "cerezas": premio(1),
           "berenjenas": premio(2), "paso_sube": paso(True), "paso_baja": paso(False), "hoyo_izquierda": hoyo_izquierda,
           "desvio": desvio, "dianas_a": grupo(1, "dianas_a"), "dianas_b": grupo(2, "dianas_b"), "dianas_c": grupo(3, "dianas_c"),
           "diana_1000": diana_1000, "diana_300": diana_300, "bono": bono, "game_over": fin}


if __name__ == "__main__":
    carpeta = sys.argv[1].rstrip("/") + "/"
    os.makedirs(carpeta, exist_ok=True)
    for n in sys.argv[2:] or ESCENAS:
        ESCENAS[n](carpeta)

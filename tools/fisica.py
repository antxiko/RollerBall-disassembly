#!/usr/bin/env python3
"""La fisica de Roller Ball en Python: un paso de la bola (0x809C-0x80FE), con las mismas tablas, los mismos enteros y los
mismos redondeos que el cartucho. tests/test_juego.py lo compara con el paso a paso.

La RAM se lee de una imagen de 64 KB (`mem`): el mapa de choques (D657), los dibujos (CE57) y los dos flippers (CD3E).
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import formatos as F  # noqa: E402

ARCO = []
for _i in range(33):
    ARCO += [_i] * F.B(0x8ED8 + _i)
_S = list(F.B(0x8EF9, 64))
SENO = (_S + _S[::-1]) * 2                   # siempre positivo: el signo lo pone quien llama
NUMERO = {}                                  # (fila, columna) del borde de la bola -> su numero
for _f in range(9):
    _a = 0x8A93 + F.B(0x8A8A + _f)
    for _c in range(9):
        if F.B(0x8AFC + 2 * _f + (_c == 0)) >> ((8 - _c) % 8) & 1:
            _p = _a
            while F.B(_p) != _c:
                _p += 2
            NUMERO[_f, _c] = F.B(_p + 1)
LADO, COS, SEN = F.B(0x8ABB, 20), F.B(0x8ACF, 20), F.B(0x8AD4, 20)
PENDIENTE = F.B(0x8B0E, 16)
MINIMA, MARGEN, NORMAL = F.B(0x8B1E, 20), F.B(0x8B32, 20), F.B(0x8B46, 20)
FUERZA, TUERCE = F.B(0x8BDD, 25) + F.B(0x8BF6, 60), F.B(0x8BF6, 60)


def signo(v):
    v &= 0xFF
    return v - 256 if v > 127 else v


def angulo(x, y):
    """0x8E01: 0 a la derecha, 40 arriba, 80 a la izquierda, C0 abajo."""
    q = (2 if x < 0 else 0) | (1 if y < 0 else 0)
    x, y = abs(x), abs(y)
    if x == y:
        if not x:
            a = None
        else:
            a = 0x20
    else:
        p, g = min(x, y), max(x, y)
        r, c = p, 0
        for _ in range(8):
            r *= 2
            c <<= 1
            if r > 255 or r >= g:
                r = (r - g) & 0xFF
                c |= 1
        a = ARCO[c]
        if x < y:
            a = 0x40 - a
    if a is None:
        return 0x40
    return (-a, a, 0x80 + a, 0x80 - a)[q] & 0xFF


def raiz(v):
    """0x8DDE: a tientas, con 128, 64, 32..."""
    b, a = 0x80, 0
    a = -b
    while True:
        a &= 0xFF
        d = v - a * a
        if d == 0:
            return a
        b >>= 1
        if d > 0:
            if not b:
                return a
            a += b
        else:
            if not b:
                return (a - 1) & 0xFF
            a -= b


def modulo(x, y):
    a = raiz(x * x + y * y)
    return a if a < 128 else 127


def por(a, e):
    return a * e >> 8


def hacia(a, n):
    """Lo que avanza n en la direccion a: (de lado, de alto). El redondeo, como 0x8E81."""
    def f(b):
        p = SENO[b] * n
        return p >> 8 if b >= 0x80 else (-p) >> 8
    return f((a - 0x40) & 0xFF), f(a)


class Paso:
    def __init__(self, mem, azar=()):
        """mem: la memoria del cartucho justo antes de mover (0x809C). azar: lo que dio 0x9C11 en este paso (de 0 a 31)."""
        self.m, self.azar = mem, list(azar)
        self.x, self.y = mem[0xE263] | mem[0xE264] << 8, mem[0xE265] | mem[0xE266] << 8
        self.vx, self.vy = signo(mem[0xE267]), signo(mem[0xE269])
        self.mapa = mem[0xCCA7] | mem[0xCCA8] << 8
        self.pantalla = mem[0xCC8B]
        self.golpeo = mem[0xCCA0]
        self.fallos = []                                               # cuando la pendiente se lee de donde no es
        self.fuera_de_tabla = 0                                        # y cuando la recta sale de otra tabla
        self.tocadas = []                                              # las casillas con que ha rebotado
        self.muelle = False

    # --- el mapa
    def solido(self, x, y):
        x, y = x & 0xFF, y & 0xFF
        f = (y >> 3) - (32 if y >= 0xF8 else 0)
        return self.byte(self.mapa + 32 * f + (x >> 3), y & 7) >> (7 - (x & 7)) & 1

    def byte(self, d, fila):
        return self.m[0xCE57 + 8 * self.m[d & 0xFFFF] + fila]

    def casilla(self, x, y):
        y &= 0xFF
        return self.mapa + 32 * ((y >> 3) - (32 if y >= 0xF8 else 0)) + ((x & 0xFF) >> 3)

    # --- los contactos (0x81A1)
    def contactos(self):
        px, py = (self.x >> 8) - 4 & 0xFF, (self.y >> 8) - 4 & 0xFF
        base = self.casilla(px, py)
        corro = [None] * 41
        for (f, c), n in NUMERO.items():
            yy, xx = (py & 7) + f, (px & 7) + c
            d = base + 32 * (yy >> 3) + (xx >> 3)
            if self.m[d] and self.byte(d, yy & 7) >> (7 - (xx & 7)) & 1:
                corro[n] = corro[n + 20] = d
        r, e, cuantos = [], 0, 0
        while e < 20:
            if corro[e] is None:
                e += 1
                continue
            c = e
            while corro[e] is not None:
                e += 1
            k = ((e + c) >> 1) % 20
            if e >= 21:
                r[0:1] = [(k, corro[k])]
                break
            r[cuantos:] = [(k, corro[k])]
            cuantos += 1
            e += 1
        return r[:cuantos]

    # --- la pared (0x82E8)
    def cuenta(self, lado, fx, fy, tx, ty):
        """0x861F: (cuantos, por que acaba). El fuera (fx, fy) y la pared (tx, ty), punto a punto hacia un lado."""
        n = 0
        dx, dy = ((1, 0), (-1, 0), (0, -1), (0, 1))[lado]
        if lado < 2:
            for n in range(14):
                if not self.solido(tx + n * dx, ty):
                    return n, 0
                if self.solido(fx + n * dx, fy):
                    return n, 1
            return 14, 0
        # en vertical, al pasar de casilla el byte alto de la direccion se estropea (0x8715 y 0x8751)
        q, w = self.casilla(fx, fy), self.casilla(tx, ty)
        fila = ty & 7
        mal = False
        while True:
            if not self.byte(w, fila) >> (7 - (tx & 7)) & 1:
                break
            if self.byte(q, fila) >> (7 - (fx & 7)) & 1:
                if mal:
                    self.fallos.append((lado, n))
                return n, 1
            n += 1
            if n == 14:
                break
            fila += dy
            if not 0 <= fila < 8:
                fila &= 7
                mal = True
                q, w = (self.mal_paso(v, dy) for v in (q, w))
        if mal:
            self.fallos.append((lado, n))
        return n, 0

    @staticmethod
    def mal_paso(d, dy):
        lo, h = (d & 0xFF) + 32 * dy, d >> 8 & 0xFF
        if dy < 0:
            return (0xFF00 if lo < 0 else 0) | lo & 0xFF               # ld a,h / sbc a,a
        return ((2 * h + (lo > 0xFF)) & 0xFF) << 8 | lo & 0xFF           # ld a,h / adc a,a

    def aparta(self):
        k = (self.lado & 1) * 2 - 1
        if self.lado < 2:
            self.y = (self.y + 256 * k) & 0xFFFF
        else:
            self.x = (self.x + 256 * k) & 0xFFFF

    def pared(self, c):
        """True si la bola estaba metida y se ha apartado."""
        self.punto, self.lado = c, LADO[c]
        k = (self.lado & 1) * 2 - 1
        tx, ty = (self.x >> 8) + signo(COS[c]) & 0xFF, (self.y >> 8) + signo(SEN[c]) & 0xFF
        fx, fy = (tx, ty + k) if self.lado < 2 else (tx + k, ty)
        fx, fy = fx & 0xFF, fy & 0xFF
        if self.solido(fx, fy):
            self.aparta()
            return True
        n1, d1 = self.cuenta(self.lado, fx, fy, tx, ty)
        n2, d2 = self.cuenta(self.lado ^ 1, fx, fy, tx, ty)
        a, lejos = d1, 0x100 * d2                                       # 0x8377 suma DE, y D aun vale d2: 256 mas alla
        if d1 != d2:
            i = (n1 + n2 - 2) & 0xFF
            a = 2
            if i < 16:
                a, lejos = PENDIENTE[i], 0
            if not d1:
                a = -a
        if lejos:
            self.fuera_de_tabla += 1
        a = (a + F.B(0x8AE8 + self.lado + lejos)) & 0xFF
        self.dir = a or (1 if self.vx <= 0 else 0xFF)
        return False

    # --- el rebote (0x83AA)
    def rebota(self, d):
        """True si ha rebotado."""
        c = self.punto
        a = (self.dir - MINIMA[c]) & 0xFF
        if a & 0x80 or a >= MARGEN[c]:
            self.dir = NORMAL[c]
        self.clase = 0
        if not self.incidencia():
            return False
        casilla, fuerte = self.m[d], None
        self.tocadas.append(casilla)
        if 0x40 <= casilla < 0x48:
            fuerte = 6, 0x2A
        elif casilla in (0x71, 0x74, 0x76, 0x17):
            fuerte = 0x0C, 0x25
        elif casilla == 0x26 and self.vx < 0:
            return False                                               # la puerta se abre
        elif casilla == 0x2E and self.vx < 0:
            fuerte = 1, 0x1F
        if fuerte:
            a = (self.azar.pop(0) - 0x0F + self.inc) & 0xFF
            if a and a < 0x7F:
                self.inc = a
        self.descompone()
        if fuerte and self.n >= fuerte[0]:
            n = (self.n >> 1) + fuerte[1]
        else:
            n = self.n >> 1
        self.compone(n)
        self.limita()
        return True

    def limita(self):
        self.vx, self.vy = max(-63, min(63, self.vx)), max(-63, min(63, self.vy))

    def incidencia(self):
        """0x83FF. False si no hay nada que rebotar."""
        self.inc = (self.dir - angulo(self.vx, self.vy)) & 0xFF
        if self.inc == 0 or self.inc >= 0x80:
            self.aparta()
            return False
        self.v = modulo(self.vx, self.vy)
        if self.v >= 7:
            return True
        if self.clase >= 3:
            return False
        if self.dir >= 0xE1:
            vx = 3
        elif self.dir >= 0x20:
            return True
        else:
            vx = -3
        self.vx, self.vy = vx, -5
        if self.pantalla == 3 and self.x >> 8 >= 0xA6:
            self.muelle = True                                          # 0x8450: a esperar al mando
        else:
            self.aparta()
        return False

    def descompone(self):
        self.n = por(self.v, SENO[self.inc])
        self.t = por(self.v, SENO[(self.inc + 0x40) & 0xFF])

    def compone(self, n):
        n = min(n, 127)
        n = min(n, raiz(0x3F01 - self.t * self.t))
        a, b = hacia((self.dir + 0x40) & 0xFF, n)
        c, d = hacia(self.dir if (self.inc + 0x40) & 0xFF < 0x80 else self.dir ^ 0x80, self.t)
        self.vx, self.vy = signo(a + c), signo(b + d)

    # --- los flippers (0x87D8)
    def flippers(self):
        m, x, y = self.m, self.x >> 8, self.y >> 8
        ix, punta = 0xCD3E, None
        while m[ix]:
            dy, dx = signo(y - m[ix + 4] - m[ix + 8]), signo(x - m[ix + 3] - m[ix + 6])
            if abs(dy) < 4 and abs(dx) < 7:
                if (dx == 0 or (dx < 0) == (m[ix + 2] >= 0x80)) and dx * dx + dy * dy < 0x2A:
                    punta = ix, dx, dy
                break
            ix += 14
        if punta and not self.golpeo:
            a = angulo(dx, dy)
            self.empujon = SENO[(a - m[ix + 10]) & 0xFF] >> 2
            a = (a - 0x40) & 0xFF
            if (a + 0x14) & 0xFF < 0x28:
                a = 0x14 if m[ix + 2] else 0xEC
            self.dir = a
            i = 0
            while a < F.B(0x8BD3 + i):
                i += 1
            self.lado = F.B(0x8BD8 + i)
            self.golpeo = m[ix + 12]
            self.clase = 3 if self.golpeo else 2
            return self.golpe(ix, 0)
        if not punta:
            self.golpeo = 0
        ix = 0xCD3E
        while m[ix]:
            a = signo(x - m[ix])
            if m[ix + 2] == 0:
                bien = a >= 0 and a < m[ix + 6]
            else:
                bien = a < 0 and a & 0xFF >= m[ix + 6]
            if bien and 0 <= signo(y - m[ix + 1]) < 0x22:
                break
            ix += 14
        else:
            return
        rx, der = signo(x - m[ix + 3]), m[ix + 2]
        ry = signo(y - m[ix + 4])
        self.lado = 0
        if (angulo(rx, ry) - m[ix + 10]) & 0x80:
            ix += 1
            self.lado = 1
            ry = signo(y - m[ix + 4])
        self.dir = m[ix + 10]
        if abs(signo(m[ix + 8]) * rx - signo(m[ix + 6]) * ry) > 0x60:
            return
        self.empujon, self.clase = FUERZA[abs(rx)], 1
        self.golpe(ix, abs(rx), der)

    def frena(self):
        if self.v >= 0x0F:
            self.t >>= 1

    def golpe(self, ix, lejos, der=0):
        mueve = signo(self.m[ix + 12])
        if not mueve:
            if self.incidencia():
                self.descompone()
                self.frena()
                self.compone(self.n >> 1)
                self.limita()
            return
        if self.clase < 2:
            self.dir = (self.dir + (-TUERCE[lejos] if der else TUERCE[lejos])) & 0xFF
        self.inc = (self.dir - angulo(self.vx, self.vy)) & 0xFF
        self.v = modulo(self.vx, self.vy)
        self.descompone()
        self.frena()
        n = -self.n if self.inc >= 0x80 else self.n
        if mueve < 0:
            if n < 0:
                return
            return self.compone(0)
        n += self.empujon
        if n < 0:
            return
        self.compone((min(n, 127) >> 1) + self.empujon)

    # --- todo (0x809C-0x80FE)
    def da(self):
        self.x, self.y = (self.x + 4 * self.vx) & 0xFFFF, (self.y + 4 * self.vy) & 0xFFFF
        antes, vueltas = (self.x >> 8, self.y >> 8), 0
        otra = True
        while otra:
            otra = False
            for c, d in reversed(self.contactos()):
                if self.pared(c):
                    if not vueltas:
                        vueltas += (self.x >> 8, self.y >> 8) == antes
                        otra = True
                    break
                if not self.rebota(d):                                 # si rebota, mira los demas contactos
                    break
        if not self.muelle:
            self.flippers()
        return self

#!/usr/bin/env python3
"""Las tablas de Roller Ball, leidas de la ROM, y la memoria que el arranque (0x9E2F) y `prepara_mesa` (0x9F02) montan con ellas."""
import os

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
with open(os.path.join(RAIZ, "rollerball.rom"), "rb") as _f:
    D = _f.read()
CASILLAS = 0xCE57                            # en la RAM: 256 dibujos de 8 bytes
MESA = 0xE3AB                                # en la RAM: 96 filas de 32 casillas


def B(a, n=None):
    return D[a - 0x8000] if n is None else D[a - 0x8000:a - 0x8000 + n]


def W(a):
    return B(a) | B(a + 1) << 8


def letra(c):
    """En el cartucho la A es la 2; la Z no existe: en su sitio hay un guion."""
    if c in (0x12, 0x1C, 0x1D, 0x1E, 0x1F):                             # el (C), y 1984 en el titulo
        return "(C)" if c == 0x12 else "1984"[c - 0x1C]
    return " ."[c] if c < 2 else "-" if c == 0x1B else chr(c + 63) if c < 0x1B else "#"


def trozos(a):
    """0x9BB4: [cuantas] casillas [salto] [cuantas] casillas ... 0. Devuelve [(desplazamiento, casillas)] y donde acaba."""
    r, d = [], 0
    while True:
        n = B(a)
        r.append((d, B(a + 1, n)))
        d += n + B(a + 1 + n)
        a += n + 2
        if B(a - 1) == 0:
            return r, a


def descomprime(a, largo, relleno=None):
    """0x9A8A: 0 y FE/FF (si `relleno` es True) llevan detras cuantas veces se repiten. `largo`: bytes de ROM."""
    o, fin = bytearray(), a + largo
    while a < fin:
        c = B(a)
        a += 1
        if c == 0 or (c >= 0xFE and relleno):
            o += bytes([c]) * B(a)
            a += 1
        else:
            o.append(c)
    return bytes(o)


def espejo(b):
    return bytes(int("{:08b}".format(v)[::-1], 2) for v in b)


def dibujos():
    """Las 256 casillas de la mesa como van a la pantalla (0x9F05-0x9F42)."""
    m = bytearray(0x800)
    a = 0xAD78
    while W(a):
        n, d = W(a), W(a + 2) - CASILLAS
        m[d:d + n] = B(a + 4, n)
        a += 4 + n
    for o, d, n in ((0xCF87, 0xCFEF, 0x68), (0xD057, 0xD06F, 0x18), (0xD097, 0xD0AF, 0x18)):
        o, d = o - CASILLAS, d - CASILLAS
        m[d:d + n] = espejo(m[o:o + n])
    o, d = 0xD0DF - CASILLAS, 0xD14F - CASILLAS
    m[d:d + 0x30] = m[o:o + 0x30]
    return bytes(m)


def solidos():
    """Las mismas, como quedan en la RAM para los choques: de la 0x26 a la 0x38 se cambian por otras (0x9FA7)."""
    m = bytearray(dibujos())
    d = 0xCF87 - CASILLAS
    m[d:d + 0x98] = B(0xB620, 0x98)
    return bytes(m)


def colores():
    """0x9F6C: 5n cuantas a b = la pareja a b, `cuantas` + 256 n veces; lo demas, tal cual."""
    a, o = 0xB4B6, bytearray()
    while len(o) < 0x800:
        c = B(a)
        if c & 0xF0 == 0x50:
            o += B(a + 2, 2) * ((B(a + 1) or 256) + 256 * (c & 15))
            a += 4
        else:
            o.append(c)
            a += 1
    return bytes(o[:0x800]), a


def sprites():
    return descomprime(0xBDDB, 0x21B)


def adornos():
    """0xA478: los 32 sprites de la mesa, con su sitio en ella: (y, x, dibujo, color). El 16 y el 17 son la bola."""
    r = []
    for i in range(32):
        a = 0xA478 + 5 * i
        r.append((B(a) << 8 | B(a + 1), B(a + 2), B(a + 3), B(a + 4)))
    return r


def mesa_pelada():
    """0xA0A8: 86 filas de 18 casillas. 0 n = n ceros; 1 = un cero; lo demas, tal cual. FF alrededor; FE y 0 detras."""
    m = bytearray([0xFF]) * 0xC00
    a, d = 0xB6B8, 2
    for _ in range(86):
        f = bytearray()
        while len(f) < 18:
            c = B(a)
            a += 1
            if c == 0:
                f += bytes(B(a))
                a += 1
            else:
                f.append(0 if c == 1 else c)
        m[d:d + 18] = f
        m[d + 18], m[d + 19] = 0xFE, 0
        d += 32
    return m, a


def clave():
    """0xA184: las casillas del mapa de choques que se cambian para saber que se ha tocado: (casilla, direccion)."""
    a, r = 0xA587, []
    while B(a) != 0xFF:
        r.append((B(a), W(a + 1)))
        a += 3
    return r


# direccion, lo que pone, castellano, ingles
TEXTOS = [
    (0xBCEF, "(C)1984 HAL LABORATORY", "(C)1984 HAL LABORATORY", "(C)1984 HAL LABORATORY"),
    (0xBD05, "WRITTEN AND PRESENTED BY SATOSHI MATSUOKA", "escrito y presentado por Satoshi Matsuoka", "by Satoshi Matsuoka"),
    (0xBD05, "THE KIMUCHI BROS.", "los hermanos Kimuchi: el kimchi, la col picante coreana, dicho en japon&eacute;s",
     "kimuchi is the Japanese word for kimchi, the spicy Korean cabbage"),
    (0xBD05, "PRODUCER S.IWATA", "productor: S.Iwata", "the producer"),
    (0xBD05, "SOUNDS H.SUGA", "sonidos: H.Suga", "the sounds"),
    (0xBD05, "CHARACTERS A.HANYU", "dibujos (<em>characters</em> son las casillas): A.Hanyu", "the drawings: characters are the tiles"),
    (0xBD05, "TITLE F.NAKAMURA", "t&iacute;tulo: F.Nakamura", "the title"),
    (0xBD8F, "ONE-PLAYER GAME", "partida para un jugador", "one player"),
    (0xBD8F, "TWO-PLAYER GAME", "partida para dos jugadores", "two players"),
    (0xBD8F, "HIT TRIGGER TO START", "pulsa el bot&oacute;n para empezar", "press the button to start"),
    (0xA443, "NOVICE", "principiante", "level 1"),
    (0xA44C, "AVERAGE", "normal", "level 2"),
    (0xA455, "EXPERT", "experto", "level 3"),
    (0xA45E, "PRO", "profesional", "level 4"),
    (0xA612, "PLAYER ONE", "jugador uno", "player 1's points"),
    (0xA612, "PLAYER TWO", "jugador dos", "player 2's points"),
    (0xA612, "HIGH SCORE", "el r&eacute;cord", "the highest score on this level"),
    (0xA612, "BONUS", "el bono", "what is added when the ball is lost"),
    (0xA612, "BALLS", "bolas, contando la que se juega", "balls, counting the one in play"),
    (0xA612, "(C).HAL", "(C) HAL", "(C) HAL"),
    (0xA39A, "SCORE", "puntos: lo que vale el hoyo", "what the hole is worth"),
    (0xA3C0, "EXTRA", "la siguiente vez, el hoyo da otra bola", "next time, the hole gives another ball"),
    (0xA573, "CLOSE TO THE EDGE", "cerca del borde", "written on the table, above the last flippers"),
    (0xBDC7, "GAME OVER", "fin de la partida", "the end"),
]


def texto(a):
    t = [("".join(letra(c) for c in s)) for _, s in trozos(a)[0]]
    return [x for x in t if x.strip()]

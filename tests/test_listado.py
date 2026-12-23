"""Lo que se afirma del cartucho, comprobado contra sus bytes y su listado."""

import os
import re
import sys
import unittest

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(RAIZ, "tools"))
import formatos as F  # noqa: E402
from fisica import ARCO, NUMERO, SENO  # noqa: E402

INS = {}
with open(os.path.join(RAIZ, "src", "rollerball.asm"), encoding="utf-8") as _f:
    for _ln in _f:
        _g = re.match(r"^\t(\S.*?)\s*;([0-9a-f]{4})", _ln)
        if _g and not _g.group(1).startswith("def"):
            INS[int(_g.group(2), 16)] = re.sub(r"\s+", " ", _g.group(1)).strip()


class Cartucho(unittest.TestCase):
    def test_cabecera(self):
        self.assertEqual(F.B(0x8000, 16), b"AB\x10\x80" + bytes(12))
        self.assertEqual(len(F.D), 16384)

    def test_los_saltos_indirectos(self):
        self.assertEqual(sorted(a for a, i in INS.items() if i.startswith("jp (")), [0x8193, 0x9302])

    def test_todas_las_zonas_y_relojes_estan_trazados(self):
        for i in range(22):
            self.assertIn(F.W(0xA212 + 2 * i), INS)
        n = 0
        for s in range(4):
            t = F.W(0x8C9E + 2 * s)
            while F.B(t) != 0xFF:
                q = F.W(t + 2)
                while F.B(q) != 0xFF:
                    self.assertTrue(F.W(q + 1) in INS or F.W(q + 1) == 0x95A8)      # 0x95A8 esta dentro de un ld de
                    n += F.W(q + 1) != 0x8192
                    q += 3
                t += 4
        self.assertEqual(n, 32)

    def test_lo_que_nadie_llama(self):
        for a, b in ((0x8463, 0x8465), (0x87D1, 0x87D8)):
            for i in INS.values():
                self.assertFalse(any("%04xh" % d in i for d in range(a, b)), i)

    def test_los_dos_fallos_de_la_fisica(self):
        self.assertEqual((INS[0x8715], INS[0x8751]), ("sbc a,a", "adc a,a"))
        self.assertEqual((INS[0x8367], INS[0x836E]), ("ld d,000h", "dec b"))


class Datos(unittest.TestCase):
    def test_acaban_donde_deben(self):
        self.assertEqual((F.colores()[1], F.mesa_pelada()[1]), (0xB620, 0xB9B3))
        self.assertEqual((len(F.sprites()), len(F.dibujos())), (1024, 2048))
        self.assertEqual(F.B(0xBFF6, 10), b"AFO" + bytes([0xFF]) * 7)

    def test_tablas_de_cuentas(self):
        self.assertEqual((len(ARCO), max(ARCO), len(SENO), SENO[0], SENO[63]), (256, 32, 256, 0, 255))
        self.assertEqual(sorted(NUMERO.values()), list(range(20)))

    def test_la_trampa(self):
        a = 0x07C0 + 0x9DF4
        self.assertEqual(a & 0xFFFF, 0xA5B4)
        self.assertEqual((F.B(0xA5B4, 3), F.B(0xA5E1, 3)), (b"\xFE\x1D\x9B", b"\x18\xA5\x9B"))
        self.assertEqual((F.B(0xA5B4) + F.B(0xA5B6) + F.B(0xA5E1) + F.B(0xA5E3)) & 0xFF, 0x4C)

    def test_textos(self):
        for a, quiere in ((0xBD05, "S.IWATA"), (0xA573, "THE EDGE"), (0xA455, "EXPERT "), (0xBD8F, "ONE-PLAYER GAME")):
            self.assertIn(quiere, F.texto(a))


if __name__ == "__main__":
    unittest.main()

"""Lo que el reensamblado no puede cazar. Sin numpy ni PIL ni BIOS: solo la ROM y el listado."""
import hashlib
import os
import re
import sys
import unittest

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(RAIZ, "tools"))
import formatos as F  # noqa: E402
from bios import Msx  # noqa: E402


def lee(*r):
    with open(os.path.join(RAIZ, *r), encoding="utf-8") as f:
        return f.read()


ASM, NOTAS = lee("src", "alpharoid.asm"), lee("src", "alpharoid.notes")
INS = [(int(m.group(2), 16), re.sub(r"\s+", " ", m.group(1).strip()), ";" in m.group(3))
       for m in re.finditer(r"^\t(?!def[bwms])([^;\n]+?)\s*;([0-9a-f]{4})(.*)$", ASM, re.M)]
DIR = {a: t for a, t, _ in INS}
DATOS = [(int(a, 16), int(b, 16)) for a, b in re.findall(r"^D 0x([0-9A-F]{4}) 0x([0-9A-F]{4})", NOTAS, re.M)]


class Ranuras(Msx):
    """El arranque con las ranuras que se le den: {ranura: lo que hay en 0x400F}."""

    def __init__(self, marcas):
        super().__init__(F.ROM, 0x4000)
        self.marcas, self.puesta = marcas, None
        for i in range(4):
            self.mem[0xFCC1 + i] = 0
        self.sp = 0xF000

    def _bios(self):
        if self.pc == 0x000C:
            self.a = self.marcas.get(self.a, 0xFF)
            self.pc = self._pop()
        elif self.pc == 0x0024:
            self.puesta = self.a
            self.pc = self._pop()
        else:
            super()._bios()


class Listado(unittest.TestCase):
    def test_la_rom(self):
        self.assertEqual(hashlib.sha256(F.ROM).hexdigest(), "c1e48c763aeb731e6c5fc4dd24e9de339f59769219657a0da94e646a145329ea")
        self.assertEqual((F.ROM[:2], F.W(0x4002), F.B(0x400F)), (b"AB", 0x4010, ord("Z")))

    def test_mitad_comentada(self):
        self.assertEqual(len(INS), 8964)
        self.assertGreaterEqual(sum(c for _, _, c in INS), len(INS) // 2)

    def test_las_llamadas_tienen_nombre(self):
        self.assertEqual(re.findall(r"call (?:n?[zc],)?L_[0-9A-F]{4}", ASM), [])

    def test_notas_en_su_sitio(self):
        malas = [a for a in re.findall(r"^[CL] 0x([0-9A-F]{4})", NOTAS, re.M) if int(a, 16) not in DIR]
        self.assertEqual(malas, [])

    def test_los_datos_no_se_pisan(self):
        d = sorted(DATOS)
        self.assertTrue(all(b <= c for (_, b), (c, _) in zip(d, d[1:])))
        self.assertFalse([a for a in DIR for x, y in d if x <= a < y])

    def test_ni_rastro_del_molde(self):
        for t in (ASM, NOTAS, lee("tools", "formatos.py"), lee("tools", "pinta.py"), lee("tools", "partida.py"), lee("tools", "escenas.py"), lee("tools", "maquina.py")):
            self.assertIsNone(re.search(r"swing|butamaru|protector|shougi|limpiador|edificio|consola", t, re.I))


class Datos(unittest.TestCase):
    def test_las_ocho_rondas(self):
        self.assertEqual([len(r) for r in F.RONDAS], [23, 45, 42, 41, 41, 32, 26, 63])
        self.assertEqual([F.linea_de_tiempo(n)[1] - F.PRIMERA for n in range(8)], [3116, 7368, 7444, 8172, 6468, 4308, 3284, 9684])
        self.assertEqual([sum(s["que"] == "base" for _, _, s in F.linea_de_tiempo(n)[0]) for n in range(8)], [3, 6, 4, 4, 4, 4, 0, 6])
        self.assertEqual(F.FIN_RONDAS, 0xBCDE)

    def test_las_veinte_especies_salen(self):
        self.assertEqual({s["especie"] for n in range(8) for _, _, s in F.linea_de_tiempo(n)[0] if s["que"] == "tanda"}, set(range(1, 21)))

    def test_la_base_final_es_la_ultima(self):
        s = F.linea_de_tiempo(7)[0][-1][2]
        self.assertTrue(s["final"])
        self.assertEqual([F.OBJETOS[o] for o in s["objetos"]], ["ACCELERATOR", "SOLID BODY", "SUPER GEAR"])

    def test_los_objetos_ofrecidos_existen(self):
        self.assertTrue(all(o < 10 for n in range(8) for _, _, s in F.linea_de_tiempo(n)[0] if s["que"] == "base" for o in s["objetos"]))

    def test_los_dibujos_encajan(self):
        """Cada dibujo de 6 x 6 acaba donde empieza el siguiente bloque."""
        ini = {a for a, _ in DATOS}
        for a in F.POSES:
            self.assertIn(F.pose(a)[1], ini)

    def test_la_mole_es_el_decorado_de_la_ronda_8(self):
        d = F.decorado(7)
        self.assertEqual(b"".join(x for x, _ in d), F.trozo(0xB694, 0x120))
        self.assertEqual(b"".join(c for _, c in d), F.trozo(0xB7B4, 0x120))

    def test_textos(self):
        self.assertEqual([F.texto(a) for a in (0x420C, 0x426D, 0x51F2, 0x5205, 0x5211, 0x7704, 0x7849, 0x7B4D, 0x7B5B)],
                         ["GOOD,YOU CLEAR THIS ROUND!!", "GAME OVER!!", "COMPUTER DESIGN BY", "SATORU MIKI", "HIROYUKI FUJIWARA", "YOU WIN!!", "SELECT ITEMS",
                          "#ROID        ", "BALGOS"])


class Codigo(unittest.TestCase):
    def test_la_ranura(self):
        """0x401D encuentra su Z en cualquier ranura; pero con otro cartucho que tambien la lleve en una anterior, coge ese."""
        for r in range(4):
            m = Ranuras({r: 0x5A})
            m.llama(0x401D)
            self.assertEqual(m.puesta, r)
            self.assertEqual(bytes(m.mem[0xFD9F:0xFDA4]), bytes([0xF7, r, 0x85, 0x41, 0xC9]))
        m = Ranuras({1: 0x5A, 2: 0x5A})
        m.llama(0x401D)
        self.assertEqual(m.puesta, 1)

    def test_rutinas_que_nadie_llama(self):
        """Ni con call o jp, ni su direccion en ninguna palabra del cartucho."""
        for a in (0x4139, 0x415B, 0x4193, 0x4195, 0x52F1):
            self.assertIn(a, DIR)
            w = bytes([a & 255, a >> 8])
            self.assertEqual([i for i in range(0x7FFF) if F.ROM[i:i + 2] == w], [], hex(a))

    def test_no_hay_azar_de_verdad(self):
        self.assertFalse([t for t in DIR.values() if t in ("ld a,r", "ld a,i")])

    def test_un_ocho_por_tanda_que_no_se_usa(self):
        """0x454B: el septimo hueco se machaca siempre, asi que el octavo no se alcanza."""
        self.assertEqual((DIR[0x4549], DIR[0x455D], DIR[0x455F]), ("ld a,008h", "cp 001h", "jp nz,hueco_siguiente"))

    def test_de_65001_en_adelante_ceros(self):
        """0x5424: de 65.001 en adelante escribe ceros."""
        for n, q in ((65000, "65000"), (65001, "00000"), (12345, "12345")):
            m = Msx(F.ROM, 0x4000)
            m.sp, m.hl, m.e, m.c = 0xF000, n, 5, 23
            m.corre_hasta(0x5424, 0x53EF)
            self.assertEqual(bytes(m.mem[m.hl:m.hl + 6]), q.encode() + b"\0")


if __name__ == "__main__":
    unittest.main()

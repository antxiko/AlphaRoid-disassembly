"""El cartucho ejecutado (tools/maquina.py) contra lo que dicen el listado y los datos. Hace falta la BIOS (variable MSX_BIOS): sin ella, falla."""
import os
import sys
import unittest

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(RAIZ, "tools"))
import escenas as E  # noqa: E402
import formatos as F  # noqa: E402
import imagenes as I  # noqa: E402
import maquina as M  # noqa: E402
import mide  # noqa: E402
import partida as J  # noqa: E402
import pinta as P  # noqa: E402
import sonidos as S  # noqa: E402

NEGRO = bytes([1]) + bytes(range(1, 256))


class Pantallas(unittest.TestCase):
    def test_portada(self):
        m = M.Maquina()
        m.enciende()
        m.cuadros(3)
        self.assertEqual(P.pantalla(P.portada()), m.indices().translate(NEGRO))

    def test_los_dibujos_de_las_ocho_rondas(self):
        """La VRAM al empezar cada ronda (menos el marcador y los sprites), byte a byte."""
        for n in range(8):
            m = M.Maquina()
            m.enciende()
            m.mem[M.RONDA] = n
            m.empieza(sigue=True)
            self.assertEqual(m.mem[M.RONDA], n)
            v, w = P.dibujos_del_vuelo(n), bytes(m.vram)
            self.assertEqual([k for k in range(0x4000) if not (0x1600 <= k < 0x1C80 or 0x3600 <= k < 0x3800) and v[k] != w[k]], [])

    def test_marcador(self):
        m = E.nueva(E.MEJORAS)
        v = P.dibujos_del_vuelo(0)
        P.marcador_del_vuelo(v, 0, 0, 3, 0)
        a, b = P.pantalla(v)[256 * 176:], m.indices(False).translate(NEGRO)[256 * 176:]
        self.assertEqual(a, b)

    def test_la_mole(self):
        """La mole del final, puesta por el cartucho y dibujada desde la ROM."""
        m = E.nueva()
        E.entra(m, 0xBCDA)
        m.mem[M.RIVALES], m.mem[M.C_ENERGIA] = 1, 0
        m.mem[M.C_ESTADO] = 0x1A
        for _ in range(3000):
            if m.z.pc == M.ELIGE:
                m.dir(0, True)
            m.hasta(M.PELEA, M.ELIGE)
            m.pulsa()
            if m.mem[M.CLASE] == 5 and m.z.pc == M.PELEA:
                break
        w = bytes(m.vram)
        v = P.Vram()
        P.mole(v)
        self.assertEqual([k for t in (0, 0x800, 0x1000) for k in range(t + 0x340, t + 0x460) if v[k] != w[k] or v[k + 0x2000] != w[k + 0x2000]], [])
        self.assertEqual([k for f in range(4, 20) for k in range(0x1814 + 32 * f, 0x1820 + 32 * f) if v[k] != w[k]], [])


class Trucos(unittest.TestCase):
    def test_teclas_escondidas(self):
        m = E.nueva()
        E.teclea(m, "code", "f1")
        self.assertEqual(m.mem[M.VIDAS], 4)
        E.teclea(m, *E.INVULNERABLE)
        self.assertEqual(m.mem[M.TRUCO], 1)
        E.teclea(m, *E.MEJORAS)
        self.assertEqual(list(m.mem[0xE3AF:0xE3B2]), [1, 1, 1])
        for i in (1, 2, 3, 0):
            E.teclea(m, *E.ARMA)
            E.teclea(m, *E.RAYOS)
            self.assertEqual((m.mem[M.ARMA], m.mem[M.RAYOS]), (i, i))
        E.teclea(m, "shift", "f3", "caps")                              # con otra tecla de esa fila apretada, no
        self.assertEqual(m.mem[M.RAYOS], 0)

    def test_saltar_la_ronda(self):
        m = E.nueva()
        for n in range(1, 8):
            E.teclea(m, "code", "f1", "f2")
            self.assertEqual(m.mem[M.RONDA], n)
        self.assertEqual(m.puntos(), 100 * 100 * sum(range(1, 8)))
        E.teclea(m, "code", "f1", "f2")
        self.assertEqual(m.mem[M.RONDA], 7)

    def test_pausa(self):
        m = E.nueva()
        E.corre(m, 5)
        m.pulsa("esc")
        self.assertEqual(m.hasta(0x5043, tope=30), 0x5043)
        m.pulsa()
        self.assertIsNone(m.hasta(M.VUELO, tope=300))
        m.pulsa("espacio")
        self.assertEqual(m.hasta(M.VUELO, tope=60), M.VUELO)

    def test_seguir_desde_la_ultima_ronda(self):
        """Arriba y el boton en la portada."""
        for arriba, ronda in ((True, 1), (False, 0)):
            m = E.nueva()
            E.teclea(m, "code", "f1", "f2")
            while m.z.pc != M.PORTADA:
                m.pulsa()
                m.hasta(M.VUELO, M.PORTADA)
            m.empieza(sigue=arriba)
            self.assertEqual((m.mem[M.RONDA], m.puntos(), m.mem[M.VIDAS]), (ronda, 0, 3))
            self.assertEqual(m.w(M.LISTA), F.RONDAS[ronda][0][0])


class Juego(unittest.TestCase):
    def test_capsulas(self):
        """La explosion 64 deja la capsula de bomba, y la 256 la de vida."""
        for n, dibujo in ((63, 0xCC), (255, 0x18), (62, None)):
            m = E.nueva(E.INVULNERABLE)
            m.mem[0xE2EB] = n
            m.mem[M.ENEMIGOS], m.mem[M.ENEMIGOS + 1], m.mem[M.ENEMIGOS + 2] = 5, 12, 1
            m.mem[M.ENEMIGOS + 6], m.mem[M.ENEMIGOS + 7], m.mem[M.ENEMIGOS + 8] = 4, 150, 60
            E.corre(m, 1)
            e = m.enemigo(0)
            self.assertEqual((e[0], e[2], e[13]) if dibujo else e[0], (3, 21, dibujo) if dibujo else 0)

    def test_el_enemigo_0_se_sale_de_la_tabla(self):
        """FALLO: su segundo sprite va a 0x1C00, detras de la tabla, y solo se ve la mitad del tiempo."""
        m = E.nueva(E.INVULNERABLE)
        E.pon_suceso(m, E.suceso_de(7))
        E.corre(m, 70)
        e = m.enemigo(0)
        self.assertEqual(e[0], 1)
        v = bytes(m.vram)
        s = bytes([e[10], e[9], e[14], e[12]])
        self.assertEqual(v[0x1B0C:0x1B10], s)
        self.assertNotIn(s, [v[0x1B80 + 4 * k:0x1B84 + 4 * k] for k in range(32)])
        self.assertEqual(v[0x1C00:0x1C04], s)

    def test_la_base_vacia(self):
        """Clase 4: se gana sin hacer nada."""
        m = E.nueva()
        E.entra(m, E.base_de(4))
        p = None
        for _ in range(100):
            m.pulsa()
            p = m.hasta(M.PELEA, M.ELIGE)
            if p == M.ELIGE:
                break
        self.assertEqual(p, M.ELIGE)

    def test_salirse_del_pasillo(self):
        """Cuesta una vida y los objetos, y la base se queda atras sin ganar."""
        m = E.nueva(E.MEJORAS)
        E.entra(m, E.base_de(0, 0))
        E.corre(m, 40)
        m.mem[M.X] = 5
        while m.z.pc == M.PELEA:
            E.corre(m, 1)
        self.assertEqual((m.z.pc, m.mem[M.VIDAS], list(m.mem[0xE3AF:0xE3B2]), m.puntos()), (M.VUELO, 2, [0, 0, 0], 0))

    def test_la_fuerza_del_golpe_del_boton(self):
        """No la pone nadie: es la del golpe anterior. 4 al caer del cielo; 2 despues de un golpe normal."""
        for antes, q in (((), 4), ((4,), 2)):
            m = E.nueva(E.INVULNERABLE)
            E.entra(m, E.base_de(0, 0))
            E.corre(m, 40)
            for d in antes:
                E.corre(m, 9, d)
                E.corre(m, 14)
            m.dir(3, True)
            vio = []
            for _ in range(12):
                m.hasta(M.PELEA)
                if m.mem[M.ALTURA]:
                    vio.append(m.mem[M.FUERZA])
            self.assertEqual(set(vio), {q})

    def test_agachado_no_le_dan_los_golpes_altos(self):
        m = E.nueva()
        E.entra(m, E.base_de(0, 0))
        E.corre(m, 40)
        g = m.guarda()
        o = []
        for d in (0, 5):
            m.recupera(g)
            for _ in range(60):                                        # el contrario, sujeto a seis de distancia
                m.mem[M.C_X] = m.mem[M.X] + 6
                E.corre(m, 1, d)
            o.append(m.mem[M.ENERGIA])
        self.assertLess(o[0], 63)
        self.assertEqual(o[1], 63)

    def test_marcador_de_65001(self):
        """FALLO: 6.500.100 puntos se escriben como 00000 00."""
        m = E.nueva()
        m.pw(M.PUNTOS, 65001)
        m.pw(0xE3A7, 65535)
        E.pon_suceso(m, F.RONDAS[0][-1][0] + 2)
        m.pulsa()
        m.hasta(0x50EE)
        v = bytes(m.vram)
        cero = F.trozo(0xBCDE + 8 * 16, 8)
        self.assertEqual([v[23 * 256 + 8 * c:23 * 256 + 8 * c + 8] for c in range(24, 29)], [cero] * 5)

    def test_musicas_y_efectos(self):
        self.assertEqual([len(S.musica(n)) for n in range(1, 6)], [2496, 1920, 4608, 576, 240])
        self.assertEqual(len({S.dato(t, b) for _, t, b in S.EFECTOS}), 21)


class Partida(unittest.TestCase):
    """La partida entera, con las teclas y sin tocar la memoria."""

    @classmethod
    def setUpClass(cls):
        cls.r = mide.mide(J.lee())

    def test_llega_al_final(self):
        self.assertIsNone(self.r["desincronizada"])
        self.assertEqual((self.r["acaba"], self.r["ronda"]), (M.FINAL, 8))

    def test_el_fondo_casilla_a_casilla(self):
        self.assertGreater(self.r["vueltas_volando"], 40000)
        self.assertEqual((self.r["casillas"], self.r["vram"]), (0, 0))

    def test_los_sucesos_a_su_hora(self):
        self.assertGreater(self.r["sucesos"], 300)
        self.assertEqual(self.r["sucesos_mal"], 0)

    def test_los_robots_dibujados(self):
        self.assertGreater(self.r["dibujos"], 5000)
        self.assertEqual(self.r["dibujos_mal"], 0)

    def test_los_golpes(self):
        self.assertGreater(self.r["golpes"], 100)
        self.assertEqual((self.r["golpes_mal"], self.r["recibidos_mal"]), (0, 0))

    def test_los_dibujos_de_cada_especie(self):
        q = self.r["especies"]
        for e in range(1, 21):
            self.assertTrue(set(q.get(e, ())) <= set(I.DIBUJOS[e]), e)


if __name__ == "__main__":
    unittest.main()

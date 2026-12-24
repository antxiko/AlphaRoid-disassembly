#!/usr/bin/env python3
"""Las cinco musicas y los efectos, sacados ejecutando el motor del cartucho: la peticion (0xEAFD la musica, un bit de 0xEAF4 los efectos) y luego la
rutina de cada interrupcion (0x55C1), sesenta veces por segundo. Lo que escribe en el PSG va a tools/psg_sintesis.py.

Uso: sonidos.py <carpeta_mp3>
"""
import os
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import formatos as F  # noqa: E402
from bios import Msx  # noqa: E402

MUSICAS = [("musica_portada", 1), ("musica_vuelo", 2), ("musica_pelea", 3), ("musica_game_over", 4), ("musica_victoria", 5)]
VUELVEN = (1, 2, 3)                                                     # las que el juego vuelve a pedir mientras dure su pantalla
# (nombre, tabla: 1 vuelo y 0 pelea, bit pedido)
EFECTOS = [("fx_entra_en_la_base", 1, 15), ("fx_vida", 1, 14), ("fx_explosion_grande", 1, 13), ("fx_explosion", 1, 12), ("fx_sale_del_suelo", 1, 11),
           ("fx_canon", 1, 10), ("fx_hs_cannon", 1, 9), ("fx_ballistic_bomb", 1, 8), ("fx_wide_beam", 1, 7),
           ("fx_cae_fuera", 0, 15), ("fx_estalla", 0, 14), ("fx_vencido", 0, 13), ("fx_golpe", 0, 12), ("fx_golpe_del_boton", 0, 11),
           ("fx_punetazo", 0, 10), ("fx_salto", 0, 9), ("fx_contrario_0", 0, 8), ("fx_contrario_1", 0, 7), ("fx_contrario_2", 0, 6),
           ("fx_contrario_3", 0, 5), ("fx_mole", 0, 3), ("fx_objeto", 0, 2)]


def dato(tabla, bit):
    """La direccion de los datos de ese efecto (0x8521)."""
    return F.W(0x8521 + 28 * tabla + 2 * (15 - bit))


class Motor(Msx):
    def __init__(self):
        super().__init__(F.ROM, 0x4000)
        self.escr = []
        self.llama(0x87CA)

    def _bios(self):
        if self.pc == 0x0093:
            self.escr.append((self.a & 15, self.e))
            self.mem[0xEF00 + (self.a & 15)] = self.e
        if self.pc == 0x0096:
            self.a = self.mem[0xEF00 + (self.a & 15)]
            self.pc = self._pop()
            return
        super()._bios()

    def cuadro(self):
        self.escr = []
        self.llama(0x55C1)
        return self.escr


CALLA = [(8, 0), (9, 0), (10, 0)]


def musica(n):
    """Los cuadros de una pasada; las que vuelven, hasta justo antes de empezar otra vez."""
    m = Motor()
    m.mem[0xEAFD] = n
    out = [m.cuadro()]
    m.mem[0xEAFD] = 0 if n not in VUELVEN else n
    while m.mem[0xEAFE]:
        out.append(m.cuadro())
        assert len(out) < 30000
    return out


def efecto(tabla, bit):
    m = Motor()
    m.mem[0xEAFA] = tabla
    m.pw(0xEAF4, 1 << bit) if hasattr(m, "pw") else (m.mem.__setitem__(0xEAF4, 1 << bit & 255), m.mem.__setitem__(0xEAF5, 1 << bit >> 8))
    out = [m.cuadro()]
    while m.mem[0xEAF6] | m.mem[0xEAF7]:
        out.append(m.cuadro())
        assert len(out) < 3000
    return out


def mp3s(carpeta):
    import psg_sintesis as ps
    os.makedirs(carpeta, exist_ok=True)
    for n, d in MUSICAS:
        c = musica(d)
        assert not ps.sonido_mudo(c), n
        k = 0 if d in VUELVEN else None
        print("%-26s %d  %5d cuadros, %5.1f s%s" % (n, d, len(c), len(c) / 60, "" if k is None else ", y vuelve a empezar"), flush=True)
        c, z = ps.desarrolla(c, k)
        ps.a_mp3(ps.sintetiza(c + [CALLA] * (0 if z else 12), 60, {7: 0xB8}), os.path.join(carpeta, n + ".mp3"), z)
    vistos = {}
    for n, t, b in EFECTOS:
        c = efecto(t, b)
        assert not ps.sonido_mudo(c), n
        q = vistos.setdefault(dato(t, b), n)
        print("%-26s tabla %d bit %2d  0x%04X %4d cuadros%s" % (n, t, b, dato(t, b), len(c), "" if q == n else "  (el mismo que %s)" % q), flush=True)
        ps.a_mp3(ps.sintetiza(c + [CALLA] * 6, 60, {7: 0xB8}), os.path.join(carpeta, n + ".mp3"), None)


if __name__ == "__main__":
    mp3s(sys.argv[1] if len(sys.argv) > 1 else "work/web")

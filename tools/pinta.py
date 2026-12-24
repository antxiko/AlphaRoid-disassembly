#!/usr/bin/env python3
"""Las pantallas de Alpha Roid dibujadas desde la ROM: transcribe las rutinas que llenan la VRAM y el mapa de fondo. Aqui no se ejecuta el juego."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import formatos as F  # noqa: E402

REGS = bytes([2, 0xE2, 6, 0xFF, 3, 0x36, 7, 1])                         # SCREEN 2, sprites de 16 x 16, borde negro
ENEMIGO_DIBUJO = {}


# ------------------------------------------------------------------ la VRAM
class Vram(bytearray):
    def __init__(self):
        super().__init__(0x4000)
        self[0x2000:0x3800] = b"\x01" * 0x1800                          # lo que deja 0x409B

    def copia(self, d, x):
        self[d:d + len(x)] = x

    def caracteres(self, e, a, c):
        """0x54DA: cuatro caracteres en los tres tercios; c = 0, con los colores de detras."""
        s = F.GIRADOS[a] if a in F.GIRADOS else F.trozo(a, 32)
        for t in (0, 0x800, 0x1000):
            self.copia(t + 8 * e, s)
            self.copia(0x2000 + t + 8 * e, bytes([c]) * 32 if c else F.trozo(a + 32, 32))

    def letra(self, ch, col, fila, color):
        """0x5348."""
        d = fila * 256 + col * 8
        self.copia(d, F.trozo(0xBCDE + 8 * (ord(ch) - 32), 8))
        self.copia(0x2000 + d, bytes([color]) * 8)
        self[0x1800 + 32 * fila + col] = (32 * fila + col) & 255

    def texto(self, t, col, fila, color):
        for i, ch in enumerate(t):
            self.letra(ch, col + i, fila, color)

    def numero(self, n, cifras, col, fila, color):
        """0x5424: de 65.001 en adelante escribe 0."""
        self.texto("%0*d" % (cifras, 0 if n >= 65001 else n), col, fila, color)

    def energia(self, v, fila):
        """0x53A6."""
        for i in range(10):
            self.letra("$" if v - 8 * i > 0 else " ", 7 + i, fila, F.B(0x539C + i))


def portada():
    """0x5223."""
    v = Vram()
    v.copia(0x0008, F.trozo(0xA468, 0x360))
    v.copia(0x0808, F.trozo(0xA468, 0x360))
    v.copia(0x2000, b"\xA1" * 0x1000)
    n = 1
    for fila in range(6, 12):
        for col in range(18):
            v[0x1806 + 32 * fila + col] = n
            n += 1
            if n == 9:                                                  # 0x5284: la primera fila se queda en ocho
                break
    v.texto(F.texto(0x51F2), 6, 17, 0xF1)
    v.texto(F.texto(0x5205), 12, 19, 0xF1)
    v.texto(F.texto(0x5211), 12, 20, 0xF1)
    return v


def dibujos_del_vuelo(n):
    """0x65B5 y 0x640D: lo que hay en la VRAM al empezar a volar en la ronda n, sin mapa ni marcador."""
    v = Vram()
    for e, a, c in ((4, 0xAD80, 0), (0x34, 0xA900, 0xA0), (0x38, 0xE876, 0xA0), (0x3C, 0xE896, 0xA0), (0x40, 0xA8C0, 0x80), (0x44, 0xA8E0, 0x80),
                    (0x48, 0xE836, 0xD0), (0x4C, 0xE856, 0x30), (0x50, 0xA858, 0), (0x54, 0xA898, 0xA0)):
        v.caracteres(e, a, c)
    for t in (0, 0x800, 0x1000):
        for d in (0x09, 0x11, 0x1F):
            v[t + d] = 1
        for d, k, c in ((0x200, 8, 0xF0), (0x208, 16, 0xA0), (0x238, 8, 0x70), (0x248, 8, 0x30), (0x250, 8, 0x50)):
            v.copia(0x2000 + t + d, bytes([c]) * k)
    for i, s in enumerate(F.sprites_del_vuelo()):
        v.copia(0x3800 + 32 * i, s)
    for t in (0, 0x1000):                                               # el decorado, dos veces: techo y suelo
        for i, (d, c) in enumerate(F.decorado(n)):
            v.copia(t + 0x420 + 8 * i, d)
            v.copia(0x2000 + t + 0x420 + 8 * i, c)
    for i, (d, c) in enumerate(F.base(n)):
        v.copia(0x1540 + 8 * i, d)
        v.copia(0x3540 + 8 * i, c)
    return v


def dibujos_de_la_pelea():
    """0x7E7C, 0x7D52: el cuadrilatero vacio."""
    v = Vram()
    for d, s in F.sprites_de_la_pelea().items():
        v.copia(0x3800 + 8 * d, s)
    for t in (0, 0x800, 0x1000):
        v.copia(t + 0x20, F.trozo(0xA3B8, 0x70))
        v.copia(0x2000 + t + 0x20, F.trozo(0xA428, 0x40))
        v.copia(0x2040 + t + 0x20, b"\x41" * 0x30)
    for f in range(22):
        v.copia(0x1800 + 32 * f, bytes([F.B(0x7B82 + f)]) * 32)
    for c in range(0, 32, 4):
        for f, x in ((0, 0x0B), (1, 7), (2, 0x0B), (3, 7), (20, 7), (21, 0x0B)):
            v[0x1800 + 32 * f + c] = x
    return v


def marcador_del_vuelo(v, ronda, puntos, vidas, record, objetos=()):
    """0x43C8."""
    v.texto(F.texto(0x4FDD), 18, 22, 0xF1)
    v.numero(ronda + 1, 1, 23, 22, 0x81)
    v.texto("UP", 21, 23, 0xF1)
    v.texto("00", 29, 23, 0x81)
    v.numero(vidas, 2, 19, 23, 0x81)
    v.numero(puntos, 5, 24, 23, 0x81)
    v.texto(F.texto(0x515D), 1, 22, 0xF1)
    v.texto(F.texto(0x516E), 1, 23, 0xF1)
    for i, o in enumerate(objetos):
        v.texto(F.SIGLAS[o], 9 + 3 * (i % 3), 22 + (i >= 3), 0x21)
    v.texto(F.texto(0x43BD), 1, 22, 0xF1)
    v.texto("00", 6, 23, 0x81)
    v.numero(record, 5, 1, 23, 0x81)


def mole(v):
    """0x7CC0: cuatro bloques iguales de cuatro filas, de los 36 caracteres del decorado 8, y dos veces a lo ancho."""
    for t in (0, 0x800, 0x1000):
        v.copia(t + 0x340, F.trozo(0xB694, 0x120))
        v.copia(0x2000 + t + 0x340, F.trozo(0xB7B4, 0x120))
    for f in range(4, 20):
        for c in range(12):
            v[0x1814 + 32 * f + c] = 0x68 + 6 * ((f - 4) % 4) + c % 6


# ------------------------------------------------------------------ el fondo del vuelo, vuelta a vuelta
class Fondo:
    """La copia del fondo de 0xE3F6 (22 filas de 32): transcribe 0x653F, 0x61A8, 0x6804, 0x6271, 0x62AA y 0x6305."""

    def __init__(self, ronda, suelo, punto=1, viejo=None):
        self.r, self.suelo, self.techo = ronda, suelo, ronda in F.TECHO
        m = self.m = bytearray(viejo or 0x2C0)
        m[:0x200] = bytes(0x200)
        p = 0x429D
        for i in range(0x180):
            if F.B(p) & 15 == 0:
                p += 1
                m[0x60 + i] = F.B(p) & 3
            p += 1
        for i in range(32):
            c = (i + 4) % 6
            for k in range(6):
                m[0x200 + 32 * k + i] = 0x84 + 6 * k + c
            if self.techo:
                m[i], m[32 + i], m[64 + i] = 0x8A + c, 0x90 + c, 0x84 + c
        self.horizonte = self.cerca = self.medio = 0
        self.vuelta, self.punto, self.falta, self.x = 0, punto, 0, 0

    def fila(self, f, x):
        a = 32 * f
        self.m[a:a + 31] = self.m[a + 1:a + 32]
        self.m[a + 31] = x

    def base(self):
        self.falta, self.x = 32, 0x10C

    def pone_suelo(self, s):
        self.suelo, self.cerca, self.medio, self.horizonte = s, 0, 0, 0

    def estrellas(self):
        """0x6804, dentro del jugador: antes que el suceso y que el suelo."""
        self.punto = self.punto * 2 & 255
        if not self.punto:
            self.punto = 1
            for f in range(3, 15):
                self.fila(f, self.m[32 * f])

    def corre(self):
        """El final de la vuelta: 0x432E."""
        v, s = self.vuelta, self.suelo
        if v & 1:
            c = self.cerca
            for k in range(3):
                self.fila(19 + k, 0x96 + 6 * k + c if s else 0)
            self.cerca = (c + 1) % 6
        if v & 3 == 2:
            q, a = self.medio, 32 - self.falta if self.falta >= 0x19 else 255
            if self.techo:
                self.fila(0, 0x8A + q)
                self.fila(1, 0x90 + q)
            x, y = 0x8A + q, 0x90 + q
            if a < 10:
                k = a if a < 4 else a - 2
                x, y = 0xA8 + k, 0xAE + k
            self.fila(17, x if s else 0)
            self.fila(18, y if s else 0)
            self.medio = (q + 1) % 6
            if self.falta:
                self.x -= 8
                self.falta -= 1
        if v & 7 == 0:
            h = self.horizonte
            self.fila(16, 0x84 + h if s else 0)
            if self.techo:
                self.fila(2, 0x84 + h)
            self.horizonte = (h + 1) % 6
        self.vuelta = v + 1 & 255


# ------------------------------------------------------------------ a puntos
def pantalla(v, sprites=False):
    """SCREEN 2 en indices de color, con cuatro sprites por linea como mucho."""
    o = bytearray(256 * 192)
    for f in range(24):
        t = f // 8 * 0x800
        for c in range(32):
            g = v[0x1800 + 32 * f + c] * 8 + t
            for y in range(8):
                p, k = v[g + y], v[0x2000 + g + y]
                a, b = k >> 4 or 1, k & 15 or 1
                i = (8 * f + y) * 256 + 8 * c
                for x in range(8):
                    o[i + x] = a if p & 0x80 >> x else b
    return bytes(o)


class Lienzo:
    def __init__(self, an, al, fondo=1):
        self.an, self.al, self.o = an, al, bytearray([fondo]) * (an * al)

    def punto(self, x, y, c):
        if 0 <= x < self.an and 0 <= y < self.al:
            self.o[y * self.an + x] = c

    def caracter(self, x, y, dc, transparente=False):
        d, k = dc
        for j in range(8):
            for i in range(8):
                c = k[j] >> 4 if d[j] & 0x80 >> i else k[j] & 15
                if c or not transparente:
                    self.punto(x + i, y + j, c or 1)

    def sprite(self, x, y, s, c):
        for j in range(16):
            w = s[j] << 8 | s[16 + j]
            for i in range(16):
                if w & 0x8000 >> i:
                    self.punto(x + i, y + j, c)

    def letra(self, x, y, ch, c):
        g = F.trozo(0xBCDE + 8 * (ord(ch) - 32), 8)
        for j in range(8):
            for i in range(8):
                if g[j] & 0x80 >> i:
                    self.punto(x + i, y + j, c)

    def texto(self, x, y, t, c=15):
        for i, ch in enumerate(t.upper()):
            self.letra(x + 8 * i, y, ch, c)

    def pose(self, x, y, a, al_reves=False):
        """Un dibujo de 6 x 6 caracteres; al reves, en espejo como lo hace 0x7BEA."""
        for i, dc in enumerate(F.pose(a)[0]):
            if dc:
                d, k = dc
                f, c = divmod(i, 6)
                if al_reves:
                    d, c = bytes(int("{:08b}".format(b)[::-1], 2) for b in d), 5 - c
                self.caracter(x + 8 * c, y + 8 * f, (d, k))

    def imagen(self):
        return imagen(self.o, self.an)


def imagen(ix, ancho=256):
    from PIL import Image
    from vdp import PALETA
    im = Image.frombytes("P", (ancho, len(ix) // ancho), bytes(ix))
    im.putpalette([c for p in PALETA for c in p] + [0] * (768 - 48))
    return im

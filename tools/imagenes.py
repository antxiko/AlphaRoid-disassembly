#!/usr/bin/env python3
"""Las imagenes fijas, dibujadas desde la ROM (tools/formatos.py y tools/pinta.py). Las grandes, a tamano real y ademas reducidas (_peq).

Uso: imagenes.py <carpeta>
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import formatos as F  # noqa: E402
import pinta as P  # noqa: E402

SPR = F.sprites_del_vuelo()
# los dibujos de cada especie, por orden (cada numero, entre cuatro, es el sprite): los que ponen las rutinas de 0x5774
GIRO = [0xB0, 0x68, 0xB8, 0xBC, 0x5C, 0x60, 0x64, 0xB4]
DIBUJOS = {1: [0x58], 2: [0x34, 0x30, 0x38], 3: [0x9C, 0xA0], 4: [0x94, 0x98], 5: GIRO, 6: [0x8C, 0x90], 7: [0x54, 0x50, 0xAC], 8: [0x54, 0x50, 0xAC],
           9: [0x3C, 0x40], 10: [0xC4, 0xC0, 0xC8], 11: [0xC4, 0xC0, 0xC8], 12: [0x3C, 0x40], 13: [0x44, 0x48, 0x4C, 0xA8, 0xA4], 14: GIRO,
           15: [0x8C, 0x90], 16: [0x70, 0x88], 17: [0x70, 0x88], 18: [0x74, 0x78, 0x58, 0x88], 19: [0x70, 0x84, 0x80, 0x7C, 0x50, 0x88],
           20: [0x70, 0x84, 0x80, 0x7C, 0x50, 0x88]}


def spr(d):
    return SPR[d >> 2]


def guarda(l, c, n, peq=0, escala=1):
    from PIL import Image
    im = l.imagen() if isinstance(l, P.Lienzo) else l
    if escala > 1:
        im = im.resize((im.width * escala, im.height * escala), Image.NEAREST)
    im.save(os.path.join(c, n + ".png"), optimize=True)
    if peq:
        im.convert("RGB").resize((im.width // peq, im.height // peq), Image.BOX).save(os.path.join(c, n + "_peq.png"), optimize=True)
    print("%-26s %d x %d" % (n, im.width, im.height), flush=True)


def portada(c):
    guarda(P.imagen(P.pantalla(P.portada())), c, "portada", 0, 2)


def paisaje(n):
    """El principio de la ronda n: estrellas, techo si lo hay, suelo, y una base puesta en medio como la pone 0x6305."""
    f = P.Fondo(n, 1)
    f.base()
    for _ in range(76):
        f.estrellas()
        f.corre()
    v = P.dibujos_del_vuelo(n)
    v.copia(0x1800, f.m)
    return P.pantalla(v)[:256 * 176]


def paisajes(c):
    for n in range(8):
        guarda(P.imagen(paisaje(n)), c, "paisaje_%d" % (n + 1), 0, 2)


ANCHO = 1024                                                            # puntos por tira: 512 vueltas
ALTO = 208


def ronda(n):
    """La ronda entera, al paso de las bases (dos puntos por vuelta), en tiras de 512 vueltas. Cada suceso, donde se lee; cada base, donde esta la
    entrada cuando la mitad ha cruzado: en su sitio del suelo."""
    lt, fin = F.linea_de_tiempo(n)
    tiras = (fin * 2 + 256) // ANCHO + 1
    l = P.Lienzo(ANCHO, tiras * ALTO)
    suelo, cam = n > 0, []
    for t, p, s in lt:
        if s["que"] == "suelo":
            cam.append((t, s["hay"]))
    dec, bas = F.decorado(n), F.base(n)

    def hay(t):
        h = suelo
        for q, x in cam:
            if t >= q:
                h = x
        return h

    def pon(x, y, f):
        """f(x, y) en la tira que toque, partido si cae en el borde."""
        k = x // ANCHO
        for j in (k, k + 1):
            f(x - j * ANCHO, y + j * ALTO)

    techo = n in F.TECHO
    for col in range(fin * 2 // 8 + 32):
        x = 8 * col
        # lo que entra por la derecha en la vuelta t esta 256 puntos mas alla
        h = hay(max(0, (x - 256) // 2)) if x >= 256 else 1
        j, i = divmod(x, ANCHO)
        if h:
            for k in range(6):
                l.caracter(i, j * ALTO + 128 + 8 * k, dec[6 * k + col % 6])
        if techo:
            for f, k in ((0, 1), (1, 2), (2, 0)):
                l.caracter(i, j * ALTO + 8 * f, dec[6 * k + col % 6])
    for q, (t, p, s) in enumerate(lt):
        x = 2 * t
        if s["que"] == "base":
            for k, b in enumerate(F.BASE_COLUMNAS):
                for f in range(2):
                    pon(x + 256 + 8 * k, 136 + 8 * f, lambda a, b2, d=bas[6 * f + b]: l.caracter(a, b2, d))
            t1 = "FINAL" if s["final"] else "CLASE %d NIVEL %d X%d" % (s["clase"], s["nivel"], s["rivales"])
            pon(x + 256, 118, lambda a, b2: l.texto(a, b2, t1, 10))
            t2 = " ".join(F.SIGLAS[o] for o in s["objetos"])
            pon(x + 256, 108, lambda a, b2: l.texto(a, b2, t2, 3))
        elif s["que"] == "tanda":
            fi = F.FICHAS[s["especie"]]
            y = 28 + (q % 3) * 26
            d = spr(DIBUJOS[s["especie"]][0])
            pon(x + 240, y, lambda a, b2: l.sprite(a, b2, d, fi[2]))
            t1 = "E%d" % s["especie"] + (" N%d" % s["nivel"] if s["nivel"] else "")
            t2 = "X%d" % s["cuantos"]
            pon(x + 258, y, lambda a, b2: l.texto(a, b2, t1, 15))
            pon(x + 258, y + 9, lambda a, b2: l.texto(a, b2, t2, 14))
            pon(x + 247, y + 17, lambda a, b2: [l.punto(a, b2 + k, 14) for k in range(0, 125 - (y + 17), 3)])
    for j in range(tiras):
        l.texto(4, j * ALTO + 180, "VUELTA %d" % (j * 512), 14)
        for x in range(0, ANCHO, 128):
            for k in range(4):
                l.punto(x, j * ALTO + 176 + k, 14)
        for x in range(ANCHO):
            l.punto(x, j * ALTO + ALTO - 6, 5)
    xf = 2 * fin + 256
    pon(xf, 90, lambda a, b2: l.texto(a, b2, "FIN DE LA RONDA %d" % (n + 1), 10))
    return l


def rondas(c):
    for n in range(8):
        guarda(ronda(n), c, "ronda_%d" % (n + 1), 2)


def especies(c):
    l = P.Lienzo(440, 21 * 20 + 8)
    for i in range(1, 22):
        y = 4 + 20 * (i - 1)
        if i < 21:
            f = F.FICHAS[i]
            l.texto(4, y + 4, "%2d" % i, 15)
            for k, d in enumerate(DIBUJOS[i]):
                l.sprite(28 + 20 * k, y, spr(d), f[2])
            l.texto(200, y + 4, "%d00 PUNTOS" % F.PUNTOS[i], 14)
            l.texto(310, y + 4, "%d %d %d" % tuple(f[4:7]), 7)
        else:
            l.texto(4, y + 4, "DISPAROS Y CAPSULAS", 15)
            for k, (d, q) in enumerate(((0x24, 15), (0x1C, 15), (0x20, 15), (0x18, 10), (0xCC, 10), (0x28, 10), (0x2C, 10))):
                l.sprite(200 + 24 * k, y, spr(d), q)
    guarda(l, c, "especies", 0, 2)


def robot(c):
    """El robot en vuelo con sus cuatro piernas, invulnerable, y la explosion."""
    l = P.Lienzo(6 * 24, 40)
    for k, (d, q) in enumerate(((0x10, 7), (0x0C, 7), (0x14, 7), (0x08, 7), (0x0C, 8))):
        x = 4 + 24 * k
        l.sprite(x, 20, spr(d), q)
        l.sprite(x, 4, spr(4), q)
        l.sprite(x, 4, spr(0), 5)
    for y in (4, 20):
        l.sprite(124, y, spr(0x28), 8)
    guarda(l, c, "robot_en_vuelo", 0, 3)


def poses(c):
    js = [a for a in F.POSES if a < 0x96FB]
    l = P.Lienzo(7 * 56, 2 * 60)
    for i, a in enumerate(js):
        l.pose(4 + 56 * (i % 7), 4 + 60 * (i // 7), a)
    guarda(l, c, "robot_en_la_pelea", 0, 2)
    l = P.Lienzo(8 * 40, 40)
    s = F.sprites_de_la_pelea()
    for i in range(8):
        for k in range(4):
            l.sprite(4 + 40 * i + 16 * (k & 1), 4 + 16 * (k >> 1), s[0x3C + 16 * i + 4 * k], 7)
    guarda(l, c, "robot_girando", 0, 2)
    l = P.Lienzo(3 * 56, 4 * 56)
    for f, q in enumerate(((0x9807, 0x96FB, 0x9933), (0xA1AF, 0x9EB7, 0xA03B), (0x9C87, 0x9DB3), (0x9A5F, 0x9B9B))):
        for k, a in enumerate(q):
            l.pose(4 + 56 * k, 4 + 56 * f, a)
    guarda(l, c, "contrarios", 0, 2)


def mole(c):
    v = P.dibujos_de_la_pelea()
    P.mole(v)
    ix = bytearray(P.pantalla(v)[:256 * 176])
    l = P.Lienzo(256, 176)
    l.o = ix
    for k in range(3):
        l.sprite(150 - 24 + 16 * k, 60, F.sprites_de_la_pelea()[0x38], 9 + k)
    guarda(l, c, "mole", 0, 2)


def letras(c):
    l = P.Lienzo(16 * 10 + 4, 4 * 10 + 4)
    for i in range(59):
        l.letra(4 + 10 * (i % 16), 4 + 10 * (i // 16), chr(32 + i), 15)
    guarda(l, c, "letras", 0, 3)


def caracteres(c):
    """Los de los disparos y el rayo ancho, los decorados y las bases."""
    v = P.dibujos_del_vuelo(0)
    l = P.Lienzo(16 * 10 + 4, 4 * 10 + 4)
    q = list(range(4, 8)) + list(range(0x34, 0x58))
    for i, e in enumerate(q):
        l.caracter(4 + 10 * (i % 16), 4 + 10 * (i // 16), (v[8 * e:8 * e + 8], v[0x2000 + 8 * e:0x2008 + 8 * e]))
    guarda(l, c, "caracteres_de_disparo", 0, 3)
    l = P.Lienzo(4 * 60, 2 * 60)
    for n in range(8):
        for i, dc in enumerate(F.decorado(n)):
            l.caracter(4 + 60 * (n % 4) + 8 * (i % 6), 4 + 60 * (n // 4) + 8 * (i // 6), dc)
    guarda(l, c, "decorados", 0, 3)
    l = P.Lienzo(4 * 72, 2 * 24)
    for n in range(8):
        b = F.base(n)
        for k, x in enumerate(F.BASE_COLUMNAS):
            for f in range(2):
                l.caracter(4 + 72 * (n % 4) + 8 * k, 4 + 24 * (n // 4) + 8 * f, b[6 * f + x])
    guarda(l, c, "bases", 0, 3)


TODO = [portada, paisajes, rondas, especies, robot, poses, mole, letras, caracteres]


def main():
    c = sys.argv[1] if len(sys.argv) > 1 else "work/web"
    os.makedirs(c, exist_ok=True)
    for f in TODO:
        if not sys.argv[2:] or f.__name__ in sys.argv[2:]:
            f(c)


if __name__ == "__main__":
    main()

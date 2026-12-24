"""Los datos del cartucho, leidos de la ROM: rondas, fichas, dibujos, decorados y textos. Solo biblioteca estandar."""
import os

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RUTA = os.environ.get("ALPHAROID_ROM") or os.path.join(RAIZ, "alpharoid.rom")
with open(RUTA, "rb") as _f:
    ROM = _f.read()


def B(a):
    return ROM[a - 0x4000]


def W(a):
    return B(a) | B(a + 1) << 8


def trozo(a, n):
    return ROM[a - 0x4000:a - 0x4000 + n]


def texto(a):
    o = ""
    while B(a):
        o += chr(B(a))
        a += 1
    return o


OBJETOS = [texto(W(0x7948 + 2 * i)) for i in range(10)]
SIGLAS = [texto(W(0x512B + 2 * i)) for i in range(10)]
PUNTOS = [B(0x48C6 + i) for i in range(22)]                             # en centenas
FICHAS = {i: list(trozo(0xB994 + 10 * (i - 1), 10)) for i in range(1, 21)}


def _rondas():
    p, o = 0xBA5C, []
    for _ in range(8):
        r = []
        while B(p) != 0xFF:
            r.append((p, B(p), B(p + 1)))
            p += 2
        o.append(r)
        p += 2
    return o, p


RONDAS, FIN_RONDAS = _rondas()
PRIMERA = 0x61                                                          # vueltas hasta el primer suceso (0x4421)


def suceso(c, e):
    """Un suceso de la lista, como lo lee 0x448A."""
    k = c & 0x3F
    if k < 0x16:
        f = FICHAS[k] if k in FICHAS else None
        return dict(que="tanda", especie=k, nivel=c >> 6, cuantos=1 if not e & 3 else f[3 + (e & 3)], ritmo=1 if not e & 3 else f[6 + (e & 3)],
                    como=f[3], espera=e & 0xFC)
    if k < 0x2B:
        final = k == 0x2A
        t = 3 if final else k - 0x16
        return dict(que="base", clase=t >> 2, nivel=t & 3, rivales=4 if final else c >> 5 & 7 | 1, final=final,
                    objetos=[e >> 5 & 7, (e >> 2 & 7) + 3, (e & 3) + 6], espera=0x90)
    return dict(que="suelo", hay=k == 0x2B, espera=e & 0xFC)


def linea_de_tiempo(n):
    """La ronda n (0 a 7): [(vuelta en que se lee, direccion, suceso)] y la vuelta en que se lee el 255."""
    t, o = PRIMERA, []
    for p, c, e in RONDAS[n]:
        s = suceso(c, e)
        o.append((t, p, s))
        t += s["espera"] or 256
    return o, t


# ---------------------------------------------------------------- dibujos de 6 x 6 caracteres
POSES = {0x8A87: "guardia", 0x8B73: "paso", 0x8C8F: "patada", 0x8D53: "patada_dada", 0x8E3F: "boton_armando", 0x8F13: "boton", 0x8FF7: "golpe_bajo",
         0x90D3: "golpe_alto", 0x91B7: "agachado", 0x947B: "golpeado", 0x9567: "vencido", 0x95D3: "golpeado_espalda", 0x968F: "vencido_espalda",
         0x96FB: "c0_avanza", 0x9807: "c0_en_pie", 0x9933: "c0_pega", 0xA1AF: "c1_golpeado", 0x9EB7: "c1_bajo", 0xA03B: "c1_alto",
         0x9C87: "c2_suelo", 0x9DB3: "c2_aire", 0x9A5F: "c3_en_pie", 0x9B9B: "c3_pega"}


def pose(a):
    """36 caracteres: None o (ocho bytes de dibujo, ocho de color)."""
    m = trozo(a, 36)
    p = a + 36
    d = []
    for x in m:
        d.append(trozo(p, 8) if x else None)
        p += 8 if x else 0
    o = []
    for x, q in zip(m, d):
        if not x:
            o.append(None)
        elif x == 0xFF:
            o.append((q, trozo(p, 8)))
            p += 8
        else:
            o.append((q, bytes([x]) * 8))
    return o, p


def decorado(n):
    """Los 36 caracteres del decorado de la ronda n: [(dibujo, colores)], seis filas de seis."""
    a = W(0x63F5 + 2 * n)
    if B(a) & 15 == 0:
        return [(trozo(a + 1 + 8 * i, 8), bytes([B(a)]) * 8) for i in range(36)]
    p, o = a + 0x144, []
    for i in range(36):
        d = trozo(a + 36 + 8 * i, 8)
        if B(a + i) == 0xFF:
            o.append((d, trozo(p, 8)))
            p += 8
        else:
            o.append((d, bytes([B(a + i)]) * 8))
    return o


def base(n):
    """Los doce caracteres de la base en la ronda n: seis de arriba y seis de abajo."""
    a, c = 0xB8D4 if n < 5 else 0xB934, B(0x6405 + n)
    o = []
    for i in range(12):
        o.append((trozo(a + 8 * i, 8), bytes([c & 0xF0 if 1 <= i <= 4 else c]) * 8))
    return o


BASE_COLUMNAS = [0, 1, 2, 3, 2, 3, 4, 5]                                 # 0x634F
TECHO = (4, 7)                                                          # 0x6466


# ---------------------------------------------------------------- sprites de 16 x 16
def espejo(s):
    r = lambda b: int("{:08b}".format(b)[::-1], 2)                       # noqa: E731
    return bytes(r(b) for b in s[16:]) + bytes(r(b) for b in s[:16])


def volcado(s):
    return bytes(s[15::-1]) + bytes(s[31:15:-1])


def _girados():
    m = {}
    lee = lambda a: m[a] if a in m else trozo(a, 32)                     # noqa: E731
    for i in range(7):
        m[W(0x5FA4 + 2 * i)] = espejo(lee(W(0x5F96 + 2 * i)))
    for i in range(7):
        m[W(0x5FC0 + 2 * i)] = volcado(lee(W(0x5FB2 + 2 * i)))
    return m


GIRADOS = _girados()                                                    # 0x656B: direccion en RAM -> 32 bytes


def sprites_del_vuelo():
    """Los 52 sprites, del 0 al 51, como los carga 0x66A4."""
    o = [trozo(a, 32) for a in (0xAD60, 0xACC0, 0xACE0, 0xAD00, 0xAD20, 0xAD40, 0xA7B8, 0xA818, 0xA838, 0xA8A0, 0xA778, 0xA798)]
    o += [trozo(0xA920 + 32 * i, 32) for i in range(29)]
    o += [GIRADOS[0xE6F6 + 32 * i] for i in range(10)]
    return o + [trozo(0xA7D8, 32)]


def sprites_de_la_pelea():
    """{numero de dibujo: 32 bytes}: chispazos, bola y el robot girando con su espejo (0x7E7C)."""
    o = {0x30: trozo(0xA778, 32), 0x34: trozo(0xA798, 32), 0x38: trozo(0xA7F8, 32)}
    for i in range(4):
        a = W(0x7E74 + 2 * i)
        for k in range(4):
            s = trozo(a + 32 * k, 32)
            o[0x3C + 16 * i + 4 * k] = s
            o[0x7C + 16 * i + 4 * (k ^ 1)] = espejo(s)
    return o


# ---------------------------------------------------------------- musica
NOTAS = [W(0x8390 + 2 * i) for i in range(64)]


def lista_de_musica(voz, m):
    p, o = W(0x87B6 + 10 * voz + 2 * m), []
    while B(p) != 0xFF:
        o.append((B(p), W(p + 1)))
        p += 3
    return o

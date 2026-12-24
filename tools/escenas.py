#!/usr/bin/env python3
"""Los GIF: el cartucho ejecutado en tools/maquina.py, foto a foto y a su ritmo (60 interrupciones por segundo). Cada
foto junta las dos tablas de sprites que el juego alterna, como las ve el ojo.

Uso: escenas.py <carpeta> [nombre...]

Las teclas escondidas (invulnerable, armas) se aprietan como en el teclado. Lo unico que se toca en la memoria es, en los GIF de especies y de contrarios,
el puntero de la lista de la ronda (0xE2F7) y la espera (0xE2FB), para que salga ya ese suceso.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import formatos as F  # noqa: E402
import maquina as M  # noqa: E402
import partida as J  # noqa: E402

AIRE = (0, 0, 256, 176)
SUELO = 0xBA64                                                          # el suceso que enciende el suelo


def gif(t, ruta, corte=None, pausa=0):
    """[(interrupcion, indices)] a un GIF: los tiempos, en centesimas acumuladas."""
    from PIL import Image
    ims, ini = [], []
    for c, ix in t:
        im = M.imagen(ix)
        if corte:
            im = im.crop(corte)
        if ims and ims[-1].tobytes() == im.tobytes():
            continue
        ims.append(im)
        ini.append(c)
    fin = t[-1][0] + 2
    cs = [round((c - ini[0]) * 100 / 60) for c in ini + [fin]]
    dur = [max(2, b - a) * 10 for a, b in zip(cs, cs[1:])]
    dur[-1] += pausa * 10
    ims[0].save(ruta, save_all=True, append_images=ims[1:], duration=dur, loop=0, optimize=False, disposal=1)
    print("%-34s %4d fotos %6.1f s %7d bytes" % (os.path.basename(ruta), len(ims), sum(dur) / 1000, os.path.getsize(ruta)), flush=True)


def ojo(m):
    """Lo que se ve en dos interrupciones seguidas: el juego alterna dos tablas de sprites (0x1B00 y 0x1B80), y aqui se juntan."""
    import ctypes as ct
    v, o = bytes(m.vram), []
    for r5, s in ((0x36, 0), (0x36, 1), (0x37, 1)):
        b = (ct.c_uint8 * (256 * 192))()
        r = bytearray(m.vr)
        r[5] = r5
        m.d.pantalla_de(b, v, bytes(r), s)
        o.append(bytes(b))
    f, a, b = o
    if a == b:
        return a
    return bytes(y if x == z else x for x, y, z in zip(a, b, f))


class Toma:
    """Va haciendo fotos cada `cada` interrupciones mientras corre."""

    def __init__(self, m, cada=2):
        self.m, self.cada, self.t = m, cada, []

    def foto(self):
        self.t.append((self.m.cuadro, ojo(self.m)))

    def sigue(self, n):
        """n interrupciones, sin mirar en que bucle esta."""
        for _ in range(0, n, self.cada):
            self.m.cuadros(self.cada)
            self.foto()

    def vuelta(self, *finales):
        """Hasta la vuelta siguiente de cualquiera de los bucles, con sus fotos."""
        s = (M.VUELO, M.PELEA, M.ELIGE, M.FINAL, M.PORTADA) + finales
        for _ in range(4000):
            p = self.m.hasta(*s, tope=self.cada)
            if p is not None:
                if not self.t or self.m.cuadro - self.t[-1][0] >= self.cada:
                    self.foto()
                return p
            self.foto()


def nueva(*trucos):
    """Una partida recien empezada; `trucos`, combinaciones de teclas que se aprietan una vuelta cada una."""
    m = M.Maquina()
    m.enciende()
    m.empieza()
    for t in trucos:
        teclea(m, *t)
    return m


def teclea(m, *t):
    m.pulsa(*t)
    m.hasta(M.VUELO, M.PELEA)
    m.pulsa()
    m.hasta(M.VUELO, M.PELEA)


INVULNERABLE, MEJORAS, ARMA, RAYOS = ("caps", "f3"), ("shift", "f2"), ("shift", "graph", "f3"), ("shift", "f3")


def corre(m, n, d=0, b=False, toma=None):
    for _ in range(n):
        m.dir(d, b)
        if toma:
            toma.vuelta()
        else:
            m.hasta(M.VUELO, M.PELEA, M.ELIGE)


def pon_suceso(m, p):
    """El suceso de la direccion p, en la vuelta siguiente."""
    m.pw(M.LISTA, p)
    m.mem[M.ESPERA] = 1


def suceso_de(especie):
    """El de nivel mas alto con mas de un enemigo."""
    o = [(s["cuantos"] > 1, s["nivel"], -s["cuantos"], p) for n in range(8) for _, p, s in F.linea_de_tiempo(n)[0] if s["que"] == "tanda" and s["especie"] == especie]
    return max(o)[3]


def base_de(clase, nivel=None):
    for n in range(8):
        for _, p, s in F.linea_de_tiempo(n)[0]:
            if s["que"] == "base" and not s["final"] and s["clase"] == clase and nivel in (None, s["nivel"]):
                return p


# ------------------------------------------------------------------ una a una
def especies(c, cuales=range(1, 21)):
    for e in cuales:
        m = nueva(INVULNERABLE)
        pon_suceso(m, SUELO)
        corre(m, 28, 3)
        pon_suceso(m, suceso_de(e))
        corre(m, 1)
        m.mem[M.ESPERA] = 0                                             # 256 vueltas hasta el siguiente
        t = Toma(m)
        for i in range(230):
            corre(m, 1, 0, False, t)
            if i > 40 and not any(m.mem[M.ENEMIGOS + 15 * k] in (1, 4) for k in range(29)) and not any(m.mem[0xE2B5 + 7 * k] for k in range(8)):
                break
        gif(t.t, os.path.join(c, "especie_%02d.gif" % e), AIRE)


def armas(c):
    casos = [("arma_de_serie", 0, 0), ("arma_hs_cannon", 1, 0), ("arma_wide_beam", 2, 0), ("arma_ballistic_bomb", 3, 0), ("arma_2d_sub_beam", 0, 1),
             ("arma_5d_sub_beam", 0, 2), ("arma_7d_sub_beam", 0, 3)]
    for n, a, r in casos:
        m = nueva(INVULNERABLE, *([ARMA] * a + [RAYOS] * r))
        assert (m.mem[M.ARMA], m.mem[M.RAYOS]) == (a, r)
        pon_suceso(m, SUELO)
        corre(m, 25, 3)
        pon_suceso(m, 0xBAEE)                                           # treinta y dos de la especie 1
        corre(m, 1)
        m.mem[M.ESPERA] = 0
        corre(m, 40)
        t = Toma(m)
        corre(m, 170, 0, True, t)
        gif(t.t, os.path.join(c, n + ".gif"), AIRE)


MOVIMIENTOS = [("robot_anda", [(3, False, 26), (7, False, 26)]), ("robot_golpe_bajo", [(4, False, 9), (0, False, 14)]),
               ("robot_golpe_alto", [(2, False, 9), (0, False, 14)]), ("robot_golpe_del_boton", [(3, True, 13), (0, False, 14)]),
               ("robot_agachado", [(5, False, 24), (0, False, 14)]), ("robot_salto_adelante", [(1, False, 34), (0, False, 24)]),
               ("robot_salto_atras", [(8, False, 34), (0, False, 24)]), ("robot_media_vuelta", [(6, False, 2), (0, False, 12), (4, False, 1), (6, False, 2), (0, False, 12)])]


def movimientos(c):
    """Uno por uno, en la base de la clase 0."""
    for n, pasos in MOVIMIENTOS:
        m = nueva(INVULNERABLE)
        entra(m, base_de(0, 0))
        corre(m, 40)
        t = Toma(m, 1)
        corre(m, 6, 0, False, t)
        for d, b, k in pasos:
            corre(m, k, d, b, t)
        gif(t.t, os.path.join(c, n + ".gif"), AIRE)


def entra(m, p, toma=None):
    """Hace salir la base del suceso p y baja a ella."""
    corre(m, 40)
    m.mem[M.SUELO] = 1
    pon_suceso(m, p)
    for _ in range(400):
        if m.z.pc == M.PELEA:
            return
        bx = m.w(M.BASE_X)
        x, y = m.mem[M.X], m.mem[M.Y]
        listo = m.mem[M.BASE] and abs(x - bx - 24) < 10
        d = 5 if listo else 3 if x < 100 and m.mem[M.BASE] else 5 if y < 0x64 else 0
        corre(m, 1, d, False, toma)
    raise AssertionError("no ha entrado")


def contrarios(c):
    """Una pelea corta contra cada clase, jugada por el buscador."""
    for k, nivel in ((0, 0), (1, 1), (2, 1), (3, 1), (4, 0)):
        m = nueva()
        entra(m, base_de(k, nivel))
        g = m.guarda()
        j = J.Jugador(m, 3, lambda *a: None)
        j.pelea(tope=1)
        m.recupera(g)
        t = Toma(m)
        for s, d, b in j.t[:420]:
            if s != "P":
                break
            m.dir(d, b)
            t.vuelta()
        gif(t.t, os.path.join(c, "contrario_clase_%d.gif" % k))


def capsulas(c):
    """64 y 256 derribados: la cuenta (0xE2EB) se adelanta en la memoria."""
    for n, v in (("capsula_bomba", 63), ("capsula_vida", 255)):
        m = nueva(INVULNERABLE, RAYOS, RAYOS, RAYOS)
        pon_suceso(m, SUELO)
        corre(m, 40, 3)
        pon_suceso(m, 0xBA5E)
        corre(m, 30)
        m.mem[0xE2EB] = v
        g = m.guarda()
        for truco in (0,):
            t = Toma(m)
            vio = None
            for i in range(260):
                q = [m.enemigo(k) for k in range(29)]
                cap = [e for e in q if e[0] == 3]
                d = 0
                if cap:
                    vio = vio or i
                    dy, dx = cap[0][8] - 12 - m.mem[M.Y], cap[0][7] - m.mem[M.X]
                    d = 5 if dy > 3 else 1 if dy < -3 else 7 if dx < -6 else 0
                elif vio:
                    break
                corre(m, 1, d, not cap, t)
            corre(m, 50, 0, False, t)
        del g
        gif(t.t[max(0, (vio or 0) - 30):], os.path.join(c, n + ".gif"))


def elegir(c):
    """La base vacia de la ronda 1, y las tres opciones de una en una."""
    m = nueva()
    entra(m, base_de(4))
    while m.z.pc != M.ELIGE:
        corre(m, 1)
    m.cuadros(4)
    t = Toma(m)
    t.sigue(50)
    for d in (5, 5, 1):
        m.dir(d)
        t.sigue(10)
        m.pulsa()
        t.sigue(40)
    m.dir(0, True)
    t.sigue(4)
    m.pulsa()
    gif(t.t, os.path.join(c, "elegir_objeto.gif"))


def fin_de_partida(c):
    """Sin tocar nada: pierde las cuatro vidas en la ronda 1."""
    m = nueva()
    while m.mem[M.VIDAS] or m.mem[M.ESTADO] != 3:
        corre(m, 1)
    t = Toma(m)
    while m.z.pc != 0x4293:                                             # el cartel calla y se va a la portada
        m.pulsa()
        t.vuelta(0x4293)
    gif(t.t, os.path.join(c, "game_over.gif"), None, 100)


def de_la_partida(c):
    """Trozos de la partida entera (tools/partida_final.txt), sin tocar la memoria."""
    teclas = J.lee()
    # primero, sin fotos, se apunta donde pasa cada cosa
    m = nueva()
    q, ant = {}, {}
    for i, (s, d, b) in enumerate(teclas):
        a = dict(r=m.mem[M.RONDA], s=s, f=m.mem[M.BASE_FINAL], k=m.mem[M.CLASE] if s == "P" else None)
        if s == "P" and ant.get("s") == "V":
            q.setdefault("base_entrada", (i - 90, i + 28))
        if ant and a["r"] != ant["r"]:
            q.setdefault("ronda_acabada", (i - 60, i + 40))
        if a["f"] and s == "P" and ant.get("s") == "V":
            q["final_entrada"] = (i - 60, i + 60)
        if a["f"] and a["k"] == 5 and ant.get("k") != 5:
            q["final_sube"] = (i - 4, i + 200)
        m.dir(d, b)
        m.hasta(M.VUELO, M.PELEA, M.ELIGE, M.FINAL, M.PORTADA)
        ant = a
    n = len(teclas)
    q["final_gana"] = (n - 170, n)
    m = nueva()
    tomas = {}
    for i, (s, d, b) in enumerate(teclas):
        m.dir(d, b)
        ab = [k for k, (x, y) in q.items() if x <= i < y]
        if ab:
            t = Toma(m)
            t.vuelta()
            for k in ab:
                tomas.setdefault(k, []).extend(t.t)
        else:
            m.hasta(M.VUELO, M.PELEA, M.ELIGE, M.FINAL, M.PORTADA)
    for k, t in tomas.items():
        gif(t, os.path.join(c, k + ".gif"), None, 100)


def portada_gif(c):
    m = M.Maquina()
    m.enciende()
    t = Toma(m)
    t.sigue(20)
    m.pulsa("espacio")
    t.vuelta()
    t.sigue(240)
    gif(t.t, os.path.join(c, "arranque.gif"))


TODO = [especies, armas, movimientos, contrarios, capsulas, elegir, fin_de_partida, de_la_partida]


def main():
    c = sys.argv[1] if len(sys.argv) > 1 else "work/web"
    os.makedirs(c, exist_ok=True)
    cuales = sys.argv[2:]
    for f in TODO:
        if not cuales or f.__name__ in cuales:
            f(c)


if __name__ == "__main__":
    main()

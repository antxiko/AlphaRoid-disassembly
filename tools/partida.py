#!/usr/bin/env python3
"""La partida entera, jugada solo con las teclas.

El jugador es un buscador: en cada decision prueba en una copia de la maquina lo que pasaria con cada direccion del mando y se queda con la mejor.
Lo que queda escrito (tools/partida_final.txt) son las teclas de cada vuelta de los tres bucles que leen el mando (0x42B6, 0x7721 y 0x78A6):
al repetirla no se busca nada ni se toca la memoria.

    partida.py busca [semilla [a medias]]   la juega y la guarda
    partida.py repite              la repite y dice como acaba
"""
import ctypes as ct
import os
import random
import sys
import time

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import formatos as F  # noqa: E402
import maquina as M  # noqa: E402

FICHERO = os.path.join(AQUI, "partida_final.txt")
SITIOS = {"V": M.VUELO, "P": M.PELEA, "E": M.ELIGE}
LETRA = {v: k for k, v in SITIOS.items()}


# ------------------------------------------------------------------ el fichero de teclas
def guarda(ruta, teclas):
    """teclas: [(letra del bucle, direccion, boton)], una por vuelta; se escriben por tandas iguales."""
    o, i = [], 0
    while i < len(teclas):
        j = i
        while j < len(teclas) and teclas[j] == teclas[i]:
            j += 1
        s, d, b = teclas[i]
        o.append("%s%d%s%d" % (s, d, "b" if b else ".", j - i))
        i = j
    with open(ruta, "w", encoding="utf-8", newline="\n") as f:
        f.write("# bucle (V vuelo, P pelea, E elegir), direccion del mando (0 quieto, 1 arriba, en el sentido del reloj), b con boton, y cuantas vueltas\n")
        for k in range(0, len(o), 20):
            f.write(" ".join(o[k:k + 20]) + "\n")


def lee(ruta=FICHERO):
    t = []
    with open(ruta, encoding="utf-8") as f:
        for ln in f:
            if ln.startswith("#"):
                continue
            for x in ln.split():
                t += [(x[0], int(x[1]), x[2] == "b")] * int(x[3:])
    return t


def repite(m, teclas, cada=None):
    """Aprieta en cada vuelta lo que diga la lista. Devuelve donde se para: 0x77AC es el final del juego."""
    for i, (s, d, b) in enumerate(teclas):
        p = m.z.pc
        if p != SITIOS[s]:
            return "vuelta %d: esta en 0x%04X y tocaba 0x%04X" % (i, p, SITIOS[s])
        if cada:
            cada(i, m)
        m.dir(d, b)
        p = m.hasta(M.VUELO, M.PELEA, M.ELIGE, M.FINAL, M.PORTADA)
        if p in (M.FINAL, M.PORTADA, None):
            return p if i == len(teclas) - 1 else "se acaba en la vuelta %d (0x%04X)" % (i, p or 0)
    return m.z.pc


# ------------------------------------------------------------------ el buscador
class Jugador:
    def __init__(self, m, semilla=1, dice=print):
        self.m, self.t, self.az, self.dice = m, [], random.Random(semilla), dice
        self.fines = (M.VUELO, M.PELEA, M.ELIGE, M.FINAL, M.PORTADA)

    def corre(self, s, d, b, n):
        """n vueltas con eso apretado; False si se sale del bucle."""
        m = self.m
        m.dir(d, b)
        p = m.vueltas(n, *[x for x in self.fines if x != SITIOS[s]], cual=SITIOS[s])
        return p == SITIOS[s]

    def hace(self, s, d, b, n):
        """Lo mismo, de verdad: vuelta a vuelta y apuntado."""
        for _ in range(n):
            if self.m.z.pc != SITIOS[s]:
                return False
            self.t.append((s, d, b))
            self.m.dir(d, b)
            self.m.hasta(*self.fines)
        return self.m.z.pc == SITIOS[s]

    # ---------------------------------------------------------------- volando
    def boton(self, k):
        """El rayo ancho hay que mantenerlo; lo demas, a golpes."""
        return self.m.mem[M.ARMA] == 2 or k % 9 != 8

    def valor_vuelo(self, antes, vivas):
        m = self.m
        if m.z.pc == M.PELEA:
            return 5000
        if m.z.pc != M.VUELO:
            return -3000
        if m.mem[M.ESTADO] == 3 or m.mem[M.VIDAS] < antes[1]:
            return -4000 + 40 * vivas - m.mem[M.CUENTA]
        v = (m.w(M.PUNTOS) - antes[0]) * 6 + 120 * (m.mem[M.VIDAS] - antes[1])
        x, y = m.mem[M.X], m.mem[M.Y]
        if m.mem[M.BASE]:                                              # hay base cruzando: a la entrada, y bajando
            bx = m.w(M.BASE_X)
            bx -= 65536 if bx > 40000 else 0
            meta = min(max(bx + 26, 0), 232)
            v -= 2.0 * abs(x - meta) + 1.2 * abs(y - (0x70 if abs(x - meta) < 24 else 0x60))
        else:
            v -= 0.25 * abs(x - 56) + 0.25 * abs(y - 64)
            for i in range(29):                                        # las capsulas, a por ellas
                e = m.enemigo(i)
                if e[0] == 3 and e[7] > 16:
                    v += 60 - 0.8 * abs(e[7] - x) - 1.0 * abs(e[8] - y)
        return v

    def vuela(self):
        m, k = self.m, 0
        while m.z.pc == M.VUELO:
            e = m.guarda_corto()
            antes = (m.w(M.PUNTOS), m.mem[M.VIDAS])
            mejor = None
            hay = any(m.mem[M.ENEMIGOS + 15 * i] for i in range(29))
            segundas = (0, 1, 5, 3, 7) if hay else (0,)
            for d in range(9):
                for d2 in segundas:
                    m.recupera_corto(e)
                    ok, vivas = True, 0
                    for a in range(4):
                        ok = ok and self.corre("V", d, self.boton(k + a), 1)
                    if ok:
                        for a in range(5):
                            if not self.corre("V", d2 if a < 2 else 0, True, 4):
                                break
                            vivas += 1
                            if m.mem[M.ESTADO] == 3:
                                break
                    v = self.valor_vuelo(antes, vivas) + self.az.random() * 0.5
                    if mejor is None or v > mejor[0]:
                        mejor = (v, d)
                    if m.z.pc == M.PELEA:
                        break
            m.recupera_corto(e)
            for a in range(4):
                if not self.hace("V", mejor[1], self.boton(k + a), 1):
                    break
            k += 4

    # ---------------------------------------------------------------- peleando
    def valor_pelea(self, a):
        m = self.m
        if m.z.pc in (M.ELIGE, M.FINAL):
            return 900
        if m.z.pc != M.PELEA:
            return -2000
        v = 0
        if m.mem[M.RIVALES] != a[2] or m.mem[M.CLASE] != a[3]:
            v += 400
        elif m.mem[M.C_ESTADO] in (0x18, 0x1A):
            v += 350
        else:
            v += 6 * (a[1] - m.mem[M.C_ENERGIA])
        v -= 7 * (a[0] - m.mem[M.ENERGIA])
        if m.mem[M.VIDAS] < a[4]:
            v -= 1500
        if m.mem[M.ESTADO] in (0x18, 0x19):
            v -= 1500
        x, cx = m.mem[M.X], m.mem[M.C_X]
        v -= 0.6 * abs(x - 0x7C) if m.mem[M.CLASE] == 5 else 0.6 * abs(abs(x - cx) - 14)      # a la mole solo se le da desde 0x7C
        if x < 30 or x > 215:
            v -= 30
        return v

    def pelea(self, tope=None):
        """Hasta salir de la base, o hasta haber vencido a `tope` contrarios."""
        m = self.m
        n, r0 = 0, m.mem[M.RIVALES]
        while m.z.pc in (M.PELEA, M.ELIGE):
            if tope and (r0 - m.mem[M.RIVALES] >= tope or m.z.pc == M.ELIGE):
                return
            if m.z.pc == M.ELIGE:
                self.elige()
                continue
            e = m.guarda_corto()
            a = (m.mem[M.ENERGIA], m.mem[M.C_ENERGIA], m.mem[M.RIVALES], m.mem[M.CLASE], m.mem[M.VIDAS])
            mejor = None
            for d in range(9):
                for b in (False, True):
                    if b and not d:
                        continue
                    for h in ((4, 10, 24) if d else (6,)):
                        m.recupera_corto(e)
                        if self.corre("P", d, b, h):
                            self.corre("P", 0, False, 34 - h)
                        v = self.valor_pelea(a) + self.az.random()
                        if mejor is None or v > mejor[0]:
                            mejor = (v, d, b, h)
            m.recupera_corto(e)
            self.hace("P", mejor[1], mejor[2], mejor[3])
            n += 1
            if n % 200 == 0:
                self.dice("   ", n, "decisiones", list(m.mem[M.ENERGIA:M.Y + 1]), "contra", m.mem[M.CLASE], list(m.mem[M.C_ENERGIA:M.C_ESTADO + 1]), m.mem[M.C_X], "quedan", m.mem[M.RIVALES])

    GUSTO = [8, 9, 7, 5, 6, 4, 0, 1, 3, 2]                              # SOLID BODY, SUPER GEAR, ACCELERATOR, 7D, HYPER JET...

    def elige(self):
        m = self.m
        of = list(m.mem[0xE3AC:0xE3AF])
        lleva = m.w(0xE3AA)
        ordena = sorted(range(3), key=lambda i: (100 if lleva >> of[i] & 1 or (3 <= of[i] <= 5 and lleva >> of[i] >> 1 & 7 and of[i] < 5 and lleva & 0x30)
                                                 else self.GUSTO.index(of[i])))
        q = ordena[0]
        self.dice("    objetos", [F.OBJETOS[x] if x < 10 else x for x in of], "->", F.OBJETOS[of[q]])
        self.hace("E", 0, False, 3)
        for _ in range(q):
            self.hace("E", 5, False, 3)
            self.hace("E", 0, False, 3)
        while m.z.pc == M.ELIGE:
            self.hace("E", 0, True, 1)

    def juega(self, ruta):
        m, t0 = self.m, time.time()
        while m.z.pc in SITIOS.values():
            r = m.mem[M.RONDA] + 1
            if m.z.pc == M.VUELO:
                self.vuela()
            else:
                self.dice("  base: ronda", r, "clase", m.mem[M.CLASE], "nivel", m.mem[M.NIVEL], "contrarios", m.mem[M.RIVALES])
                self.pelea()
            self.dice("%6d vueltas  %5.0f s  ronda %d  %8d puntos  %2d vidas  objetos %s  en 0x%04X" % (
                len(self.t), time.time() - t0, m.mem[M.RONDA] + 1, m.puntos(), m.mem[M.VIDAS], [F.SIGLAS[i] for i in range(10) if m.w(0xE3AA) >> i & 1], m.z.pc or 0))
            guarda(ruta, self.t)
        return m.z.pc


def prioridad():
    ct.windll.kernel32.SetPriorityClass(ct.windll.kernel32.GetCurrentProcess(), 0x8000)


def main():
    import functools
    di = functools.partial(print, flush=True)
    m = M.Maquina()
    m.enciende()
    m.empieza()
    if sys.argv[1:2] == ["busca"]:
        prioridad()
        s = int(sys.argv[2]) if len(sys.argv) > 2 else 1
        ruta = os.path.join(M.RAIZ, "work", "busca_%d.txt" % s)
        j = Jugador(m, s, di)
        if len(sys.argv) > 3:                                          # sigue una partida a medias
            j.t = lee(sys.argv[3])
            di("sigue desde", len(j.t), repite(m, j.t))
        p = j.juega(ruta)
        di("acaba en 0x%04X" % (p or 0), ruta)
        return
    r = repite(m, lee(sys.argv[2] if len(sys.argv) > 2 else FICHERO))
    print("acaba en", r if isinstance(r, str) else "0x%04X" % (r or 0), " puntos", m.puntos(), " vidas", m.mem[M.VIDAS], " ronda", m.mem[M.RONDA] + 1, " cuadros", m.cuadro)
    sys.exit(0 if r == M.FINAL else 1)


if __name__ == "__main__":
    main()

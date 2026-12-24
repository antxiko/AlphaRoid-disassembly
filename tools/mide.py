#!/usr/bin/env python3
"""Repite la partida entera y va cotejando lo que dicen las tablas de la ROM con lo que hace el cartucho. Uso: mide.py [fichero de teclas]"""
import collections
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import formatos as F  # noqa: E402
import maquina as M  # noqa: E402
import partida as J  # noqa: E402
import pinta as P  # noqa: E402

FIN_VUELTA, DANO, DANO_MOLE, DANO_JUGADOR, PREPARADO = 0x43A9, 0x6CA2, 0x6C50, 0x6D1E, 0x4489


def dibujo_en_vram(v, a, primero):
    """Bytes distintos entre el dibujo de la ROM y sus 36 caracteres en el tercer tercio."""
    n = 0
    for i, dc in enumerate(F.pose(a)[0]):
        if dc:
            g = 0x1000 + 8 * (primero + i)
            n += sum(x != y for x, y in zip(dc[0] + dc[1], v[g:g + 8] + v[0x2000 + g:0x2008 + g]))
    return n


def mide(teclas, m=None, dice=lambda *a: None):
    m = m or M.Maquina()
    m.enciende()
    m.empieza()
    r = dict(vuelos=0, vueltas_volando=0, vueltas_peleando=0, casillas=0, sucesos=0, sucesos_mal=0, vram=0, dibujos=0, dibujos_mal=0, golpes=0, golpes_mal=0,
             recibidos=0, recibidos_mal=0, maximo_enemigos=0, vidas_perdidas=0, desincronizada=None)
    visto, dib, sale = collections.defaultdict(set), set(), collections.Counter()
    f, t, plan, prev = None, 0, None, None
    m._para[PREPARADO] = 0
    nuevo = True
    hitos = []
    vv = 3
    for i, (s, d, b) in enumerate(teclas):
        r["vidas_perdidas"] += m.mem[M.VIDAS] < vv
        vv = m.mem[M.VIDAS]
        if m.z.pc != J.SITIOS[s]:
            r["desincronizada"] = i
            break
        if s == "V":
            if nuevo or prev != "V":
                n = m.mem[M.RONDA]
                f = P.Fondo(n, m.mem[M.SUELO])
                v, w = P.dibujos_del_vuelo(n), bytes(m.vram)
                r["vram"] += sum(v[k] != w[k] for k in range(0x4000) if not (0x1600 <= k < 0x1C80 or 0x3600 <= k < 0x3800))
                r["vuelos"] += 1
                t, plan = F.PRIMERA, {p: x for _, p, x in F.linea_de_tiempo(n)[0]}
                nuevo = False
            r["vueltas_volando"] += 1
            r["casillas"] += sum(x != y for x, y in zip(f.m, m.mem[0xE3F6:0xE6B6]))
            l0 = m.w(M.LISTA)
            m.dir(d, b)
            p = m.hasta(FIN_VUELTA, M.PELEA, M.VUELO, M.PORTADA)
            if p == FIN_VUELTA:
                f.estrellas()
                t -= 1
                l1 = m.w(M.LISTA)
                if l1 != l0:
                    r["sucesos"] += 1
                    e = plan.get(l0)
                    ok = t == 0 and (e is not None or F.B(l0) == 255)
                    r["sucesos_mal"] += not ok
                    if e:
                        t = e["espera"] or 256
                        if e["que"] == "base":
                            f.base()
                        if e["que"] == "suelo":
                            f.pone_suelo(int(e["hay"]))
                f.corre()
                n = 0
                for k in range(29):
                    q = M.ENEMIGOS + 15 * k
                    if m.mem[q]:
                        n += 1
                        if m.mem[q] in (1, 4) and m.mem[q + 13]:
                            visto[m.mem[q + 2]].add(m.mem[q + 13])
                r["maximo_enemigos"] = max(n, r["maximo_enemigos"])
                ro = m.mem[M.RONDA]
                m.hasta(M.VUELO, M.PELEA, M.ELIGE)
                nuevo = m.mem[M.RONDA] != ro
            else:
                nuevo = True
                if m.z.pc == M.VUELO and l0 == m.w(M.LISTA):
                    nuevo = False
            if nuevo and p != M.PELEA:
                hitos.append((i, "ronda", m.mem[M.RONDA] + 1, m.puntos(), m.mem[M.VIDAS]))
        elif s == "P":
            r["vueltas_peleando"] += 1
            if prev != "P":
                hitos.append((i, "base", m.mem[M.CLASE], m.mem[M.NIVEL], m.mem[M.RIVALES], m.puntos()))
            a, c = m.w(0xE909), m.w(0xE90D)
            v = bytes(m.vram)
            if a in F.POSES and m.mem[0xE8EF] and not m.mem[0xEAC4]:
                r["dibujos"] += 1
                r["dibujos_mal"] += dibujo_en_vram(v, a, 0x44) != 0
                dib.add(a)
            if c in F.POSES and m.mem[0xE8EC] and m.mem[M.C_ESTADO] != 0x1A and m.mem[M.CLASE] < 4:
                r["dibujos"] += 1
                r["dibujos_mal"] += dibujo_en_vram(v, c, 0x20) != 0
                dib.add(c)
            m.dir(d, b)
            while True:
                p = m.hasta(DANO, DANO_MOLE, DANO_JUGADOR, M.VUELO, M.PELEA, M.ELIGE, M.FINAL, M.PORTADA)
                q = -(m.z.e - 256) if m.z.e > 127 else m.z.e
                if p == DANO:
                    r["golpes"] += 1
                    r["golpes_mal"] += q != (m.mem[M.FUERZA] * (4 - m.mem[M.NIVEL]) << m.mem[0xE3B0])
                    sale[q] += 1
                elif p == DANO_MOLE:
                    r["golpes"] += 1
                    r["golpes_mal"] += q != m.mem[M.FUERZA] >> 1
                    sale["mole %d" % q] += 1
                elif p == DANO_JUGADOR:
                    r["recibidos"] += 1
                    r["recibidos_mal"] += q != 16 >> m.mem[0xE3B1]
                else:
                    break
        else:
            m.dir(d, b)
            m.hasta(M.VUELO, M.PELEA, M.ELIGE, M.FINAL, M.PORTADA)
        prev = s
        if i % 5000 == 0:
            dice(i, m.mem[M.RONDA] + 1, m.puntos())
    r.update(acaba=m.z.pc, puntos=m.puntos(), vidas=m.mem[M.VIDAS], ronda=m.mem[M.RONDA] + 1, cuadros=m.cuadro, vueltas=len(teclas), hitos=hitos,
             dibujos_vistos=sorted("%04X" % x for x in dib), dano=dict((str(k), n) for k, n in sale.items()), especies={k: sorted(x) for k, x in sorted(visto.items())})
    r["ejecutado"] = [a for a in range(0x4000, 0xC000) if m.visto[a]]
    return r


if __name__ == "__main__":
    r = mide(J.lee(*sys.argv[1:2]), dice=lambda *a: print(*a, flush=True))
    with open(os.path.join(M.RAIZ, "work", "medidas.json"), "w", encoding="utf-8") as h:
        json.dump(r, h, indent=1)
    for k, v in r.items():
        if k != "ejecutado":
            print(k, v)
    print("direcciones ejecutadas", len(r["ejecutado"]))

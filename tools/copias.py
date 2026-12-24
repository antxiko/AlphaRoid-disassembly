#!/usr/bin/env python3
"""Las otras copias del juego contra la nuestra: que bytes cambian y, de las que cambian la portada, su imagen (ejecutando la copia montada como
cartucho, con la llamada de 0x405F que a todas les han quitado puesta otra vez).

Uso: copias.py <carpeta con los volcados> [carpeta de las imagenes]
"""
import glob
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import formatos as F  # noqa: E402

# (nombre, trozo del nombre del fichero, donde esta 0x4000 y donde 0x8000)
COPIAS = [("disco", "Alpha Roid (1986)(Pony Canyon)(JP).dsk", 0x1C07, 0x6007), ("europea", "Alpharoid (1986)(Ponyca, Eaglesoft)", 0x94F, 0x494F), ("vanguard", "04-Vanguard [Hack of Alpha", 0x147, 0x42C0),
          ("robot_newgames", "Issue 01 - 03-Robot [Hack of Alpha", 0x147, 0x4220), ("zexad", "02-Zexad [Hack of Alpha", 0x45F, 0x44B0),
          ("robot_super", "Super MSX - 25-Robot", 0x535F, 0x9444), ("robot_top100", "Top 100 MSX - 81-Robot", 0x270, 0x4352)]


def monta(carpeta, q, a, b):
    f = [x for x in glob.glob(os.path.join(glob.escape(carpeta), "**", "*"), recursive=True) if q in os.path.basename(x)][0]
    with open(f, "rb") as h:
        d = h.read()
    return bytearray(d[a:a + 0x4000] + d[b:b + 0x4000])


def trozos(x):
    o, i = [], 0
    while i < 0x8000:
        if x[i] != F.ROM[i]:
            j = i
            while j + 1 < 0x8000 and any(x[k] != F.ROM[k] for k in range(j + 1, min(j + 6, 0x8000))):
                j += 1
            o.append((i, j + 1))
            i = j
        i += 1
    return o


def main():
    vistas = {}
    for n, q, a, b in COPIAS:
        x = monta(sys.argv[1], q, a, b)
        t = trozos(x)
        print("%s: %d bytes en %d trozos" % (n, sum(p != r for p, r in zip(x, F.ROM)), len(t)))
        for i, j in t:
            s = bytes(x[i:j])
            print("   0x%04X %4d  %s" % (0x4000 + i, j - i, s.replace(b"\0", b"|").decode("ascii", "replace").replace("\ufffd", ".") if any(s) and j - i > 3 and sum(32 <= c < 127 or c == 0 for c in s) > 0.9 * len(s) else s[:24].hex(" ")))
        if len(sys.argv) > 2 and n not in ("disco", "europea"):
            import subprocess
            r = os.path.join(sys.argv[2], "copia_%s.png" % n)
            tmp = os.path.join(F.RAIZ, "work", "_copia.bin")
            x[0x5F:0x62] = F.ROM[0x5F:0x62]
            with open(tmp, "wb") as h:
                h.write(x)
            subprocess.check_call([sys.executable, __file__, "--foto", tmp, r])
            os.remove(tmp)
            with open(r, "rb") as h:
                c = h.read()
            if c in vistas:
                print("   la portada, igual que", vistas[c])
                os.remove(r)
            vistas.setdefault(c, n)


def foto(rom, ruta):
    import maquina as M
    with open(rom, "rb") as h:
        m = M.Maquina(h.read())
    m.enciende()
    m.cuadros(3)
    im = M.imagen(m.indices())
    im.resize((512, 384), 0).save(ruta)


if __name__ == "__main__":
    foto(*sys.argv[2:4]) if sys.argv[1] == "--foto" else main()

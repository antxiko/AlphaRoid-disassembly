# Por dentro

## Rehacer la ROM

La imagen no se distribuye. Con la tuya en la raíz como `alpharoid.rom` (32.768 bytes, sha1 `97e7d0ee40c7d6ce1a8edf7b06e5014e6745cfda`):

    make comprueba    # el sha256 del volcado
    make              # el listado, el reensamblado byte a byte y las comprobaciones
    make test         # las pruebas (las del juego necesitan gcc y una BIOS de MSX)
    make web          # las páginas, con Jekyll

## Las cifras

| | |
|---|---|
| bytes | 32.768 |
| de ellos, código | 17.015 |
| y datos, con nombre | 15.753 |
| bytes sin identificar | 0 |
| instrucciones | 8.964 |
| instrucciones comentadas | 4.593 (51,2 %) |
| rutinas y etiquetas | 778 |

## Las comprobaciones

En la partida entera, contra lo calculado desde la ROM:

- el fondo, en 50.490 momentos del vuelo: **0 casillas distintas**;
- 23.457 robots de las peleas: **0 distintos**;
- los 391 golpes dados y los 18 recibidos quitan lo que dice la fórmula.

El ritmo está medido en nuestro emulador, no en un MSX. En una máquina de verdad, la pelea podría ir algo más lenta.

## Escrito con un compilador

*Suposición nuestra:* el programa no está hecho a mano en ensamblador. Las variables tienen sitio fijo, los parámetros van siempre por los mismos registros, hay una biblioteca de multiplicar y dividir al final, y hasta saltos a la instrucción siguiente.

## El azar no es azar

Es una cuenta que empieza en cero en cada ronda. **A las mismas teclas, la misma partida.**

## La memoria

| Zona | Qué hay |
|---|---|
| 0xE00E | veinte disparos |
| 0xE0FE | veintinueve enemigos |
| 0xE396 | la cuenta que hace de azar |
| 0xE398 | la energía |
| 0xE3A1 | la ronda |
| 0xE3A2 | las vidas |
| 0xE3A3 | los puntos |
| 0xE3AA | los objetos |
| 0xE3F6 | una copia del fondo |
| 0xE8F7 | la energía del contrario |

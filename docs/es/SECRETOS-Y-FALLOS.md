# Secretos y fallos

## Seguir la partida

En la portada, **empuja hacia arriba mientras pulsas el botón** (`boton_en_la_portada`, 0x52D8). Empiezas en la última ronda a la que llegaste, con cero puntos y tres vidas. El juego no lo dice en ningún sitio.

## Las teclas escondidas

Funcionan jugando (`teclas_escondidas`, 0x503B). Hay que apretarlas a la vez:

| Teclas | |
|---|---|
| **CODE y F1** | vidas, una tras otra, hasta 99 |
| **CAPS y F3** | invulnerable, o deja de serlo |
| **SHIFT y F2** | ACCELERATOR, SUPER GEAR y SOLID BODY de golpe |
| **SHIFT, GRAPH y F3** | cambia de arma |
| **SHIFT y F3** | cambia los rayos de los lados |
| **CODE, F1 y F2** | acaba la ronda, con su premio. Volando, y menos en la 8 |

Las tres de F3 y la de F2 cambian en cada momento que las mantienes: hay que dar un toque corto.

## Las bases vacías

La primera de la ronda 1 y la última de la 3 **no tienen a nadie**. Entra y elige.

## Estrellas hechas de programa

Para repartir las estrellas por el cielo hace falta una lista de números al azar. El juego no la lleva: **lee sus propias instrucciones** como si fueran números (`vuela`, 0x429D).

## Los fallos

- **El primer enemigo parpadea.** Para enseñar más cosas a la vez, el juego alterna dos órdenes de pintado. En uno de ellos, al primero le toca un sitio que el MSX no mira.
- **La patada del botón no tiene fuerza propia.** Pega con la del golpe anterior. Si acabas de caer sobre él, vale 4; si acabas de dar un puñetazo, 2.
- **El marcador se rompe** a partir de 6.500.100 puntos: pone ceros.
- **Con otro cartucho delante puede no arrancar.** Para encontrarse a sí mismo busca una letra Z, y otros de la casa también la llevan. *Lo hemos probado simulando las ranuras.*

## Los restos

- Cinco rutinas que nadie llama, y 48 bytes de colores que no usa nadie.
- La octava tanda de enemigos: el juego prevé ocho a la vez y nunca pasa de siete.

## Las otras copias

![Zexad](../imagenes/copia_zexad.png)

*«Zexad», italiana de 1988, con rótulo nuevo y los textos traducidos. Los objetos se llaman «tiro veloce» o «spada laser».*

![Robot](../imagenes/copia_robot_newgames.png)

*«Robot»: «juego preparado por MMG Softmsx para Tapioca». Tú eres ROBOT, y los contrarios, CLONI.*

![Vanguard](../imagenes/copia_vanguard.png)

*«Vanguard» borró el rótulo, y con él algo de más: por eso sale basura.*

- **La cinta europea**, de Eaglesoft, lleva el mismo juego.
- **Un volcado marcado [a]** cambia la forma de encontrarse por la que usaba Konami, y pone «RAUND» donde debía decir ROUND. *Suposición nuestra:* sale de una tirada anterior.
- Otro volcado, con un solo byte cambiado, **deja las vidas quietas** para siempre.

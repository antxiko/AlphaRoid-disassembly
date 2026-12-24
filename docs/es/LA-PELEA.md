# La pelea

Los dos empiezan con la misma energía, **63**. Se recupera sola, muy despacio.

## Los golpes

«Adelante» es hacia donde miras.

![golpe alto](../imagenes/robot_golpe_alto.gif)

*Arriba y adelante: puñetazo alto. Fuerza 2.*

![golpe bajo](../imagenes/robot_golpe_bajo.gif)

*Abajo y adelante: puñetazo con la rodilla en el suelo. Fuerza 2.*

![patada](../imagenes/robot_golpe_del_boton.gif)

*Botón y adelante: patada alta. Tiene [una rareza](SECRETOS-Y-FALLOS.html).*

![agachado](../imagenes/robot_agachado.gif)

*Abajo: te agachas, y de paso das una patada. Los golpes altos no te dan. Fuerza 2.*

![salto adelante](../imagenes/robot_salto_adelante.gif)

![salto atrás](../imagenes/robot_salto_atras.gif)

*Arriba: saltas dando vueltas. Al soltar, caes con los pies por delante. **Fuerza 4**, la mejor.*

![media vuelta](../imagenes/robot_media_vuelta.gif)

*Abajo y atrás: te das la vuelta.*

![anda](../imagenes/robot_anda.gif)

## Cuánto quitan

La fuerza **se multiplica según el nivel del contrario**: por cuatro al más flojo, por uno al más duro. A los flojos los tumban cuatro caídas encima; a los duros, dieciséis.

Cada golpe suyo te quita 16. Es decir, al cuarto caes.

**Ojo con los lados.** Quien se sale del pasillo cae al vacío. Si es él, has ganado; si eres tú, pierdes una vida, los objetos y la base.

## Los contrarios

En el marcador todos se llaman **BALGOS**. Hay cuatro, y cada uno pelea a su manera:

![todos](../imagenes/contrarios.png)

![el verde](../imagenes/contrario_clase_0.gif)

**El verde** espera a tenerte cerca y da una patada alta. Agáchate.

![el azul](../imagenes/contrario_clase_1.gif)

**El azul** avanza pegando sin parar, una vez abajo y otra arriba.

![el rojo](../imagenes/contrario_clase_2.gif)

**El rojo** salta sobre ti, y pega al caer. No retrocede nunca.

![el amarillo](../imagenes/contrario_clase_3.gif)

**El amarillo** va y viene: pega cuatro pasos sí y cuatro no.

*Aquí juega un programa nuestro, con las teclas.*

## La última base

![los cuatro seguidos](../imagenes/final_entrada.gif)

Los cuatro, uno detrás de otro y al máximo nivel. Luego eliges un objeto y subes hasta el último:

![el último](../imagenes/final_sube.gif)

**Es una pared**, y no se mueve. Lo que pega es una bola que rebota por la pantalla (`mueve_mole`, 0x735D). A la pared solo se le hace daño desde **un sitio exacto**, y cada golpe cuenta la mitad.

![la pared](../imagenes/mole.png)

*Está hecha con las mismas piezas que el paisaje de la ronda 8.*

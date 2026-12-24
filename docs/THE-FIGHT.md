# The fight

Both start with the same energy, **63**. It comes back by itself, very slowly.

## The blows

"Forward" is the way you are facing.

![high blow](imagenes/robot_golpe_alto.gif)

*Up and forward: high punch. Strength 2.*

![low blow](imagenes/robot_golpe_bajo.gif)

*Down and forward: punch with one knee on the floor. Strength 2.*

![kick](imagenes/robot_golpe_del_boton.gif)

*Button and forward: high kick. It has [an oddity](SECRETS-AND-BUGS.html).*

![crouching](imagenes/robot_agachado.gif)

*Down: you crouch, and kick while you are at it. High blows do not hit you. Strength 2.*

![jump forward](imagenes/robot_salto_adelante.gif)

![jump back](imagenes/robot_salto_atras.gif)

*Up: you jump, spinning. Let go and you land feet first. **Strength 4**, the best.*

![turning round](imagenes/robot_media_vuelta.gif)

*Down and back: you turn round.*

![walking](imagenes/robot_anda.gif)

## How much they take

Strength **is multiplied according to the opponent's level**: by four for the weakest, by one for the toughest. Four landings on top bring down the weak ones; the tough ones take sixteen.

Each of its blows takes 16 from you. That is, you go down at the fourth.

**Mind the sides.** Whoever steps off the corridor falls into the void. If it is the opponent, you have won; if it is you, you lose a life, the items and the base.

## The opponents

On the scoreboard they are all called **BALGOS**. There are four, and each fights in its own way:

![all of them](imagenes/contrarios.png)

![the green one](imagenes/contrario_clase_0.gif)

**The green one** waits until you are close and gives a high kick. Crouch.

![the blue one](imagenes/contrario_clase_1.gif)

**The blue one** comes forward hitting without stopping, once low and once high.

![the red one](imagenes/contrario_clase_2.gif)

**The red one** jumps on you, and hits as it lands. It never backs away.

![the yellow one](imagenes/contrario_clase_3.gif)

**The yellow one** comes and goes: it hits for four steps and rests for four.

*Here a program of ours is playing, with the keys.*

## The last base

![the four in a row](imagenes/final_entrada.gif)

All four, one after another and at the top level. Then you choose an item and go up to the last one:

![the last one](imagenes/final_sube.gif)

**It is a wall**, and it does not move. What hits you is a ball bouncing around the screen (`mueve_mole`, 0x735D). The wall can only be hurt from **one exact spot**, and each blow counts half.

![the wall](imagenes/mole.png)

*It is made of the same pieces as the landscape of round 8.*

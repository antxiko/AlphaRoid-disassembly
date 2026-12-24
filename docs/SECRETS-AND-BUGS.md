# Secrets and bugs

## Carrying on the game

On the title, **push up while you press the button** (`boton_en_la_portada`, 0x52D8). You start on the last round you reached, with zero points and three lives. The game does not say so anywhere.

## The hidden keys

They work while playing (`teclas_escondidas`, 0x503B). Press them together:

| Keys | |
|---|---|
| **CODE and F1** | lives, one after another, up to 99 |
| **CAPS and F3** | invulnerable, or no longer |
| **SHIFT and F2** | ACCELERATOR, SUPER GEAR and SOLID BODY all at once |
| **SHIFT, GRAPH and F3** | changes weapon |
| **SHIFT and F3** | changes the side beams |
| **CODE, F1 and F2** | finishes the round, with its bonus. Flying, and not on the 8th |

The three with F3 and the one with F2 change every moment you hold them: give them a short tap.

## The empty bases

The first of round 1 and the last of round 3 **have nobody in them**. Go in and choose.

## Stars made of program

To scatter the stars across the sky you need a list of random numbers. The game does not carry one: **it reads its own instructions** as if they were numbers (`vuela`, 0x429D).

## The bugs

- **The first enemy flickers.** To show more things at once, the game alternates two painting orders. In one of them, the first enemy gets a place the MSX does not look at.
- **The button's kick has no strength of its own.** It hits with that of the previous blow. If you have just landed on it, 4; if you have just punched, 2.
- **The scoreboard breaks** from 6,500,100 points on: it shows zeros.
- **With another cartridge in front it may not start.** To find itself it looks for a letter Z, and others by the same house have it too. *We tested it by simulating the slots.*

## The leftovers

- Five routines nothing calls, and 48 bytes of colours nothing uses.
- The eighth batch of enemies: the game allows for eight at once and never goes past seven.

## The other copies

![Zexad](imagenes/copia_zexad.png)

*"Zexad", Italian, from 1988, with new lettering and the texts translated. The items are called things like "tiro veloce" or "spada laser".*

![Robot](imagenes/copia_robot_newgames.png)

*"Robot": "game prepared by MMG Softmsx for Tapioca". You are ROBOT, and the opponents, CLONI.*

![Vanguard](imagenes/copia_vanguard.png)

*"Vanguard" erased the lettering, and a bit too much along with it: that is why rubbish shows.*

- **The European tape**, by Eaglesoft, holds the same game.
- **A dump marked [a]** swaps its way of finding itself for the one Konami used, and says "RAUND" where it should say ROUND. *A guess of ours:* it comes from an earlier batch.
- Another dump, with a single byte changed, **keeps the lives still** for ever.

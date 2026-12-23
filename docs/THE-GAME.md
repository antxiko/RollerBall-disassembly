# The game

A pinball table four screens tall. The ball moves over it pixel by pixel; when it leaves through the top or the bottom, the picture runs twenty rows and the next screen appears.

![a game](imagenes/partida.gif)

*45 seconds of a game on AVERAGE, from the moment the ball reaches the top. It is played by a program (`tools/partida.py`) that only presses the flipper keys. Nothing changed in memory.*

## The controls

| | keyboard | joystick |
|---|---|---|
| left flipper | ESC or TAB | button 1 |
| right flipper, and the plunger | BS, SELECT or RETURN | button 2 |
| start | space bar | button 1 on either of them |
| pause, and carry on | STOP | STOP |

You play with whatever you started with: the keyboard if it was the space bar, or that joystick (`botones`, 0x9B90).

## Starting

![the title and the menu](imagenes/titulo.gif)

On the menu, up and down choose one or two players, and left and right choose the level. All four levels are the same table with the same rules: the only thing that changes is how many steps the ball takes in each frame (`mueve_bola`, 0x8071).

| level | steps per frame |
|---|---|
| NOVICE | 3 |
| AVERAGE | 4 |
| EXPERT | 5 |
| PRO | 7 |

Each level keeps its own high score, until the computer is switched off.

## Launching

![the launch](imagenes/lanzamiento.gif)

The right-hand control pulls the plunger: all the way in 31 frames, half a second. Let go and the ball climbs all four screens in one run. Too little and it does not get there: with 20 frames it falls back onto the plunger, and with 25 it makes it onto the table.

![the plunger](imagenes/muelle.png)

## The four screens

| | |
|---|---|
| ![screen 1](imagenes/pantalla_1.png) | ![screen 2](imagenes/pantalla_2.png) |
| ![screen 3](imagenes/pantalla_3.png) | ![screen 4](imagenes/pantalla_4.png) |

There are two flippers on each, and all eight move at once. The ball is only lost below the fourth. What each thing does is in [The table](THE-TABLE.html).

![the flippers](imagenes/flippers.gif)

*First the left one, then the right one, then both. The ball has been moved away so that they can be seen.*

## The bonus

The prizes raise the bonus a thousand at a time, up to 99,000. There is also a multiplier, from 1 to 9. When the ball is lost, the bonus is added as many times as the multiplier says.

![counting the bonus](imagenes/bono.gif)

*Here the bonus has been set by hand to 12,000 and the multiplier to 3: that makes 36,000 points.*

With each ball the table goes back to how it was at the start: letters off, targets standing, and the bonus and the multiplier at one (`mesa_nueva`, 0xA002).

## Two players

Three balls each. They take turns ball by ball; if one has none left, the other carries on (`fin_de_bola`, 0x8F39). The score of whoever is playing blinks.

![the end](imagenes/game_over.gif)

*Both on their last ball, set by hand. The high score is player 2's.*

## The demo

If nothing is touched on the title screen, after 15 seconds it plays by itself.

![the demo](imagenes/demostracion.gif)

It cannot play: when the ball is in the lower part of the screen, each flipper is decided on the toss of a coin every 32 to 63 steps (`mando`, 0x9B18). Any button leads to the menu.

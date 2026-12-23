# The table

![the whole table](imagenes/mesa.png)

*The four screens in a row, at their real size: 176 by 688 pixels. The ball is missing.*

In the GIFs on this page the ball has been placed by hand in front of each thing, so as not to wait for it to get there. What happens next is the cartridge's doing.

## The points

The game stores the points divided by ten: the last zero is always painted. Here they are as they appear on screen.

| | points | bonus |
|---|---|---|
| round bumper | 1,000 | |
| slingshot | 10 | |
| spinner, each turn | 30 | |
| drop target | 300 | see below |
| target that moves a fruit | 300 | |
| green target on screen 1 | 300 | 1,000 |
| yellow target on screen 3 | from 1,000 to 10,000 | |
| A, B or C on screen 1 | 500; the one that completes the three, 1,500 | 1,000 on completing them |
| A, B or C on screen 3 | 500 | |
| A, B or C on screen 4 | 500 | 1,000 |
| the other lanes | 500 | 1,000 for the two outer ones on screen 1 |
| ring | 100 | |
| right hole, screen 1 | from 1,000 to 50,000 | 1,000 |
| left hole, screen 4 | 3,000 | |
| three bells | 10,000 | 1,000, and the multiplier goes up |
| three cherries | 5,000 | 1,000 |

## The round bumpers

![off and on](imagenes/boton.png)

There are seven. They throw the ball back hard and light up for three frames.

| | | |
|---|---|---|
| ![1](imagenes/boton_1.gif) | ![2](imagenes/boton_2.gif) | ![3](imagenes/boton_3.gif) |
| ![4](imagenes/boton_4.gif) | ![5](imagenes/boton_5.gif) | ![6](imagenes/boton_6.gif) |
| ![7](imagenes/boton_7.gif) | | |

## The slingshots

![the eight slingshots](imagenes/gomas.png)

*Top, at rest; bottom, when hit: three frames in another colour and a little wider. They are the red ones and the white ones.*

If the ball arrives slowly, a slingshot is just another wall.

| | | | |
|---|---|---|---|
| ![1](imagenes/goma_1.gif) | ![2](imagenes/goma_2.gif) | ![3](imagenes/goma_3.gif) | ![4](imagenes/goma_4.gif) |
| ![5](imagenes/goma_5.gif) | ![6](imagenes/goma_6.gif) | ![7](imagenes/goma_7.gif) | ![8](imagenes/goma_8.gif) |

## The spinners

One on each screen. They turn the way the ball is going, faster the faster it goes, and slow down (`rel_molinete`, 0x951A).

| | | | |
|---|---|---|---|
| ![1](imagenes/molinete_1.gif) | ![2](imagenes/molinete_2.gif) | ![3](imagenes/molinete_3.gif) | ![4](imagenes/molinete_4.gif) |

There are three different drawings: ![a](imagenes/molinete_a.gif) ![b](imagenes/molinete_b.gif) ![c](imagenes/molinete_c.gif)

## Screen 1: A, B, C and the hole

Going through the three lanes raises what the black hole on the right is worth: 1,000, 2,000, 3,000, 5,000, 10,000, 20,000, 30,000 and 50,000 (`valores_hoyo`, 0xA392).

![A, B and C](imagenes/letras_arriba.gif)

The hole is closed. The two white targets below it open it.

![the hole](imagenes/hoyo.gif)

On reaching 50,000, SCORE changes to EXTRA, and the next time the ball goes into the hole it gives another ball. One at most for each ball played.

![the extra ball](imagenes/extra.gif)

*The hole has been set to 30,000 by hand, with A and B already lit, and opened by hand too.*

The green target on the right:

![the green target](imagenes/diana_300.gif)

*The border of the screen turns green for seven frames. So does the black of the scoreboards: it is the MSX's colour 0, which is transparent and lets the border show through.*

## Screen 2: the fruit

![bell, cherries and eggplant](imagenes/frutas.png)

*The Z is part of the eggplant's drawing. The ROM does not say why.*

Six targets at the sides, in pairs: the green ones move the first window, the red ones the second and the yellow ones the third. The border of the screen lights up in that colour. The fruit moves on by 6 to 13 places on a strip of four (`tiras`, 0xA408):

| window | strip |
|---|---|
| 1 | bell, eggplant, bell, cherries |
| 2 | cherries, bell, cherries, eggplant |
| 3 | eggplant, cherries, eggplant, bell |

When all three stop on the same one:

| | |
|---|---|
| ![bells](imagenes/campanas.gif) | **Three bells**: 10,000 points and the multiplier goes up |
| ![cherries](imagenes/cerezas.gif) | **Three cherries**: 5,000 points. The gap between screens 1 and 2 saves the next ball, and the left hole on screen 4 throws upwards |
| ![eggplants](imagenes/berenjenas.gif) | **Three eggplants**: no prize. The gap throws the ball down, and so does the left hole |

*The windows have been left by hand about to match.*

The gap, after the cherries and after the eggplants:

| | |
|---|---|
| ![the gap going up](imagenes/paso_sube.gif) | ![the gap going down](imagenes/paso_baja.gif) |

With the cherries it saves one ball and goes out. With the eggplants it stays like that until cherries or bells come up, or the ball is lost. The bells only remove the downward one.

## The letters and the targets

The lanes with A, B and C on screens 3 and 4 are the same ones: what lights up on one lights up on the other. All three together raise the multiplier (`zona_letra`, 0x945E).

![B, A and C](imagenes/letras_abajo.gif)

On screen 3, each letter points to three targets. With the letter lit, each target that drops gives 1,000 of bonus. Going through the letter raises them again, if all three were down.

| A | B | C |
|---|---|---|
| ![A's](imagenes/dianas_a.gif) | ![B's](imagenes/dianas_b.gif) | ![C's](imagenes/dianas_c.gif) |

*With the letter lit by hand.*

On the left of that same screen is the target that pays a thousand points more each time, up to 10,000. The counter below says how much comes next.

![the thousands target](imagenes/diana_1000.gif)

## Screen 4: the hole, the channel and the gate

The left hole throws the ball down. When the four targets on the right are down, it throws it up along the channel, as far as screen 2. As it goes through the channel, everything goes back to how it was.

![the left hole](imagenes/hoyo_izquierda.gif)

The one on the right is where each ball appears: it drops it onto the plunger.

The four yellow rings (three on screen 3 and one on screen 4) open the gate in C's lane. Without it, a ball going down there is lost; with it, the ball goes back to the flipper and the gate closes.

![the gate](imagenes/desvio.gif)

# The physics

One ball, with no decimals and no multiplication: the Z80 has neither. `tools/fisica.py` does the same sums in another language, and the tests compare them with the cartridge over 7,000 steps of two played games: the ball is always in the same place and at the same speed.

## The units

The position is kept in 256ths of a pixel. The speed is one signed byte per axis, in 64ths of a pixel per step. A frame is three to seven steps, depending on the level.

Rolling, it never goes over 63: almost one pixel per step. Only the plunger, the throws from the holes and a flipper hit go beyond that, up to 127.

## The tables

| | |
|---|---|
| the squares from 0 to 255 | worked out at start-up (`prepara`, 0x9E2F) |
| the angle of each slope | 256 values, packed into 33 bytes (`repite_arco`, 0x8ED8) |
| the sine | a quarter turn in 64 bytes (`cuarto_de_seno`, 0x8EF9) |

A full turn is 256, not 360, so that it fits in a byte. The square root is looked up in the table of squares, by trial (`raiz`, 0x8DDE).

## One step

1. **Move** the ball as its speed says (`paso_avanza`, 0x809C).
2. **Look for contacts** (`contactos`, 0x81A1). The ball is a circle 9 pixels wide, with 20 on its edge. They are compared with the pixels of the table underneath; each unbroken group of matches is a contact, and the middle one counts.
3. **Find the wall** (`pared`, 0x82E8). From the pixel touched, it counts how many unbroken pixels there are on each side. One stair every many pixels is an almost straight wall; one every few, a sloping one. That gives the angle.
4. **Bounce** (`rebota`, 0x83AA).
5. **The flippers**, separately (`flippers`, 0x87D8).
6. **Gravity**: every three steps, one more unit downwards (0x8101).

![the twenty pixels](imagenes/bola.png)

*The edge of the ball, with the number of each pixel.*

## The table you see and the one you touch

![the table and the collision map](imagenes/choques.png)

*On the left, what you see. On the right, what the ball feels: in grey, wall; in red, bumpers; in purple, slingshots; in green, drop targets; in yellow, the other prize tiles.*

They are two different maps. The signs, the arrows and the flippers are painted but are not in the collision map. And some tiles have a different shape to the touch: the posts between the lanes, for instance, have a rounded tip so that the ball does not stay on top.

## The bounce

The speed is split in two: the part going into the wall and the part going along it. The second stays the same. The first comes back at half.

| | the part going into the wall |
|---|---|
| wall, target | half |
| round bumper | half plus 42, if it came in at 6 or more |
| slingshot | half plus 37, if it came in at 12 or more |
| yellow target on screen 3 | half plus 31 |

In the last three, the angle is also twisted a little at random (`choca_fuerte`, 0x8585).

The ball never stays still: if it touches an almost flat floor at a speed below 7, it gets a nudge of 3 towards the downhill side and 5 upwards (0x8431).

## The flippers

Each one goes through 21 positions (`prepara_posturas`, 0x8A3A), one per step, although only three drawings are seen on screen.

![the three drawings](imagenes/flippers.png)

If it is still, it is a wall. If it is going up, the ball gets a push of 25 to 77, bigger the further it is from the pivot (`fuerza_pala`, 0x8BDD). The angle it leaves at also depends on where it is hit (`tuerce_pala`, 0x8BF6): that is how you aim. If it is going down, it does not push.

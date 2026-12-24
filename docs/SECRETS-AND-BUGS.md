# Secrets and bugs

## The trap against copies

A cartridge copied into the computer's RAM stops working properly, on purpose.

When it sets up the table, the program goes through a list of tiles and writes them to memory (`mesa_clave`, 0xA184). Two of those addresses do not belong to the table: they are **in the program itself**, 0x9B1D and 0x9BA5. On a cartridge nothing happens, because ROM cannot be written to. In a copy in RAM, those two bytes change the code:

| | was | becomes |
|---|---|---|
| 0x9B1D, when reading a flipper | `jr z` | `cp`: it always carries on down the demo's path, and **the flippers move by themselves** |
| 0x9BA5, when reading a button | `jr nz` | `jr`: the button never counts |

Anyone who took those two entries out of the list ran into the second part. During the game, `pausa_y_copia` (0x999C) adds up four bytes of the list, and if they do not come to 0x4C it **turns the game into a demo**. The address of the list does not appear in the program: it comes from adding 0x07C0, which is stored at start-up, and 0x9DF4.

Both have been tested by running the cartridge from RAM, as it is and with the list changed.

## CAPS silences the demo

With CAPS on, the demo plays in silence. During a game it changes nothing (`suena`, 0xA65D).

## Two bugs in the bounces

To find out which way a wall faces, the game counts the unbroken pixels it has on each side of the hit. There are two mistakes there. They are hardly noticeable, because the angle is then checked to see if it is possible (`rebota`, 0x83AA).

**It reads the wrong tile.** To move to the tile above or below, it has to add or subtract 32 to a two-byte address. For the high byte it has `sbc a,a` where `sbc a,0` was needed (0x8715), and `adc a,a` where `adc a,0` was needed (0x8751). The address comes out wildly wrong, and instead of the table it reads the MSX BIOS, the end of RAM or the cartridge itself. In 4,000 steps of a game on NOVICE it happens in 47.

**It reads the wrong table.** When it looks up the angle of a straight wall it adds a register that sometimes carries a 1 from the previous count, and it reads 256 bytes further on: in the table of the flippers' strength (0x8377). In the same 4,000 steps, 6 times.

`tools/fisica.py` repeats both bugs; without them, the ball does not follow the same path.

## The flippers write over themselves

This bug is in the cartridge, but there it cannot be seen. When it moves the flippers, the game uses the same pointer (0xCCA3) for two things: where to note each one's position (`mueve_flippers`, 0x9075) and which table its drawing comes from (0x90FB). If the left one changes drawing, the pointer is left on the table, and the right one's position is written over the drawings (`postura`, 0x89B9).

In ROM that write is lost. In RAM it is not:

![the flippers, spoiled](imagenes/flippers_ram.gif)

*The disk version, without the patch that fixes it.*

HAL ran into it when it put the game onto the 1990 disk [Hal Game Collection Vol. 2](https://antxiko.github.io/HalGameCollection2-disassembly/THE-PROGRAMS.html). It did not change the pointer: it added a patch that writes the drawings again every time the flippers are placed.

## The score goes round

It is six digits and the fixed zero. Past 9,999,990 it starts again: from 9,999,500, a round bumper leaves 500.

## Borrowed letters

The table lacks two letters to write GAME OVER: the M and the V. Their places are taken by an arrow on screen 3 and the white slingshot on the right of screen 2. When the game ends the program puts the letters on top (0x8F9B). The arrow turns into an M and the slingshot into two Vs, but it cannot be seen, because the game always ends on screen 4 and does not move from there.

## Leftovers

- At the end of the ROM, after the sprites, it says **AFO** (0xBFF6). Nothing reads it. That it is *aho*, "fool" in Japanese, is only a guess.
- Two bits of program that nothing reaches: 0x8463, two bytes long, and 0x87D1, which would have been another way into `donde` (0x87A8).
- Two unused signs: the A and the B unlit, on their own (0xA270).

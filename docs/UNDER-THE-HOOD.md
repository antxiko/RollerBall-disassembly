# Under the hood

## Rebuilding the ROM

The image is not distributed. With yours in the root as `rollerball.rom` (sha1 `44baa180f6c9e0f140ac1f0afae75c412cb06b9e`, 16,384 bytes):

    make comprueba    # the sha256 of the dump
    make              # trace, listing, byte-for-byte reassembly and checks
    make test         # the tests (the game ones need PIL, numpy and an MSX1 BIOS with its BASIC)
    make imagenes     # the pictures on the site (needs PIL and numpy)
    make gif          # the GIFs (the BIOS too)
    make musica       # the MP3s (needs lameenc and the BIOS)
    make web          # the pages, with Jekyll

`make verify` reassembles the listing with pasmo and compares it with the ROM. `make sanity` checks what reassembling cannot see: that no data is being read as code and that not one byte is left unassigned.

## The numbers

| | |
|---|---|
| bytes of code | 8,083 |
| bytes of data, all named | 8,301 |
| bytes unidentified | 0 |
| instructions | 4,387 |
| instructions commented | 2,097 (47.8%) |
| routines and labels | 529 |

The names in the listing are in Spanish.

## The memory

The ROM takes up 0x8000 to 0xBFFF.

| address | what is there |
|---|---|
| 0xC800, 0xC900 | the squares, low byte and high byte |
| 0xCA00, 0xCB00 | arctangents and sines |
| 0xCC00 | the sums for the collisions |
| 0xCCAE | the edge of the ball, shifted from 0 to 7 pixels |
| 0xCD3E | the two flippers on the screen |
| 0xCD5B, 0xCDD9 | the 21 positions of the left and right ones |
| 0xCE57 | the 256 tile drawings |
| 0xD657 | the collision map: 96 rows of 32 tiles |
| 0xE264, 0xE266 | the column and height of the ball; 0xE267 and 0xE269, its speed |
| 0xE26E | 0, game; 0xFF, demo |
| 0xE29A, 0xE29D | the two players' points |
| 0xE2EC | the timers |
| 0xE3AB | the table you see |
| 0xEEAB | the sound |

## The table

It is 86 rows of 18 tiles in 763 bytes (`mesa`, 0xB6B8): a 0 is followed by how many gaps come in a row, and a 1 is a single gap. The signs, the bumpers and the targets are painted on top. The 32 sprites are in a list with their place on the whole table (`sprites_mesa`, 0xA478); when the screen runs, the height of all of them is worked out again.

![the tiles](imagenes/casillas.png)

![the sprites](imagenes/sprites.png)

*The 256 tiles and the 32 sprite drawings, in the cartridge's order.*

## The zones

A lane or a hole is not a tile but a rectangle. Each screen has a list of height bands, and each band its columns with the routine that goes with them (`t_zonas`, 0x8C9E). `una_vez` (0x8194) makes the routine run only on the way in: if the ball was already in a zone on the previous step, it takes its return address off the stack and leaves that way.

## The timers

Everything that lasts a while (a lit bumper, a spinner, the fruit, the blinking score) is one of the 22 timers in `relojes` (0x92D7). Each one goes down by one per frame, and its routine is called with what is left.

## Jumping into the middle of an instruction

The program saves bytes by entering in the middle of other instructions. At 0x9222 there is this:

    9222  inc c
    9223  dec c
    9224  jr nz,9228
    9226  dec (hl)
    9227  cp 34h

The second byte of `cp 34h` is 0x34, which on its own is `inc (hl)`. Coming from above, one is subtracted and the `cp` does nothing useful; jumping to 0x9228, one is added. There are thirteen places like this, marked in the listing.

## The tools

| | |
|---|---|
| `tools/z80run.py`, `ciclos.py`, `cartucho_run.py` | a Z80 with its cycles, and the MSX around it |
| `tools/fisica.py` | one step of the ball, without running the cartridge |
| `tools/pantallas.py` | the title and the table, built from the ROM; the tests compare them with the VRAM and find no differences |
| `tools/partida.py`, `escenas.py` | the player and the GIFs |
| `tools/sonidos.py`, `psg_sintesis.py` | the MP3s |

The GIFs run at MSX speed, going by the cycles of each instruction. On PRO, with seven steps, the cartridge does not always make it in time: in ten seconds it misses some 55 frames out of 600.

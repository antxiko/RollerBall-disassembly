# Roller Ball - commented disassembly

*(También [en español](README.es.md).)*

The commented disassembly of **Roller Ball** (HAL Laboratory, 1984) for the MSX, a 16 KB cartridge: a pinball table four screens tall.

- **100 %** of the binary explained: 8,083 bytes of code and 8,301 of named data; not one byte unassigned.
- **47.8 %** of the instructions commented, 529 routines and labels.
- The listing reassembles into the dump **byte for byte** (`make verify`).
- Everything on the table, with its points: [THE TABLE](docs/THE-TABLE.md). The sums behind the ball, reproduced step by step: [THE PHYSICS](docs/THE-PHYSICS.md).
- The trap against copies, the two bugs in the bounces and other finds are in [SECRETS AND BUGS](docs/SECRETS-AND-BUGS.md).
- Every picture and sound comes from reading the ROM or running it on a Z80 written in Python.

The site: <https://antxiko.github.io/RollerBall-disassembly/>
(in Spanish: <https://antxiko.github.io/RollerBall-disassembly/es/>).

## Rebuilding it

The ROM image is not distributed. Put yours in the root as `rollerball.rom` (sha1 `44baa180...`) and run `make`. The details are in [UNDER THE HOOD](docs/UNDER-THE-HOOD.md).

## Legal

The game belongs to HAL Laboratory and its rights holders. The licence in `LICENSE` covers only the tools, comments, analysis and documentation here. See [LEGAL-NOTICE.md](LEGAL-NOTICE.md).

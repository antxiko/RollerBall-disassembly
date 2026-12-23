# The sound

There is no background music: only effects, one at a time, using all three voices. They come from running the cartridge's sound engine 60 times a second and synthesising what it writes to the PSG (`tools/sonidos.py`); they are not recorded from an MSX.

Many hits have two sounds: one for screens 1 and 2 and another for 3 and 4 (`suena_segun`, 0x9ACD).

| Hits, on screens 1 and 2 | |
|---|---|
| A lane (0xA8EF) | <audio controls src="audio/pasillo_1.mp3"></audio> |
| A round bumper (0xAACF) | <audio controls src="audio/boton_1.mp3"></audio> |
| A slingshot on 1 and 2; a round bumper on 3 and 4 (0xA985) | <audio controls src="audio/golpe.mp3"></audio> |
| A target (0xAB19) | <audio controls src="audio/diana_1.mp3"></audio> |
| A prize target (0xAC39) | <audio controls src="audio/premio_1.mp3"></audio> |
| A spinner (0xA8CB) | <audio controls src="audio/molinete_1.mp3"></audio> |

| Hits, on screens 3 and 4 | |
|---|---|
| A lane (0xAA32) | <audio controls src="audio/pasillo_2.mp3"></audio> |
| A slingshot (0xAA53) | <audio controls src="audio/goma_2.mp3"></audio> |
| A target (0xAAAE) | <audio controls src="audio/diana_2.mp3"></audio> |
| A prize target (0xAAB2) | <audio controls src="audio/premio_2.mp3"></audio> |
| A spinner (0xAC67) | <audio controls src="audio/molinete_2.mp3"></audio> |
| A ring, with the gate already open (0xABA0) | <audio controls src="audio/anilla.mp3"></audio> |
| A ring opens the gate (0xAB64) | <audio controls src="audio/abre_puerta.mp3"></audio> |
| The four targets on screen 4 (0xAAF4) | <audio controls src="audio/cuatro_dianas.mp3"></audio> |

| The controls | |
|---|---|
| The plunger, pulled all the way (0xA902) | <audio controls src="audio/muelle.mp3"></audio> |
| A flipper (0xAA25) | <audio controls src="audio/flipper.mp3"></audio> |

| The fruit | |
|---|---|
| The fruit spinning (0xAC9D) | <audio controls src="audio/gira_fruta.mp3"></audio> |
| It stops on a bell (0xA9E4) | <audio controls src="audio/campana.mp3"></audio> |
| It stops on cherries (0xA9D4) | <audio controls src="audio/cereza.mp3"></audio> |
| It stops on an eggplant (0xABB3) | <audio controls src="audio/berenjena.mp3"></audio> |
| Three bells (0xA958) | <audio controls src="audio/campanas.mp3"></audio> |
| Three cherries (0xA9F4) | <audio controls src="audio/cerezas.mp3"></audio> |
| Three eggplants (0xABE2) | <audio controls src="audio/berenjenas.mp3"></audio> |

| The holes and channels | |
|---|---|
| A hole lets the ball go (0xA99B) | <audio controls src="audio/lanza.mp3"></audio> |
| The gap throws the ball down (0xAC11) | <audio controls src="audio/tira_abajo.mp3"></audio> |
| The ball has gone past below the left hole on screen 4 (0xAAB6) | <audio controls src="audio/aviso.mp3"></audio> |
| It goes up the channel (0xABC6) | <audio controls src="audio/canal.mp3"></audio> |
| It goes down the left lane of screen 2 (0xABD4) | <audio controls src="audio/curva.mp3"></audio> |

| The game | |
|---|---|
| An extra ball (0xACFB) | <audio controls src="audio/bola_mas.mp3"></audio> |
| Counting the bonus (0xACC0) | <audio controls src="audio/bono.mp3"></audio> |
| GAME OVER (0xAD38) | <audio controls src="audio/game_over.mp3"></audio> |

The ones that last as long as the thing itself (spinners, fruit and warning) and the bonus count do not end on their own; here are a few seconds of each. The spinner's gets longer as it slows down, and here it runs at a fixed speed. The plunger's is shorter if it is pulled less.

## How it is written

Each sound is a list of one-byte commands (`toca`, 0xA710):

| | |
|---|---|
| 00-1F | wait that many frames; 1F, as many as the game has set |
| 20-2F | write the next byte to that PSG register |
| 30-32 | raise or lower the volume of a voice |
| 33 | jump somewhere else |
| 34, 35 | call another list and return |
| 36, 37 | repeat a stretch |
| 38, 3A, 3C | raise or lower the pitch of a voice |
| 3D | the end |
| 40-FF | a note: the top two bits say which voice |

Each one has an importance (`t_importancia`, 0xA6EF). A new one only silences the one playing if it matters as much or more. The channel warning matters least of all.

# El sonido

No hay música de fondo: son efectos, y suena uno cada vez, con las tres voces. Salen de ejecutar el motor del cartucho 60 veces por segundo y sintetizar lo que escribe en el PSG (`tools/sonidos.py`); no están grabados de un MSX.

Muchos golpes tienen dos sonidos: uno para las pantallas 1 y 2 y otro para la 3 y la 4 (`suena_segun`, 0x9ACD).

| Los golpes, en las pantallas 1 y 2 | |
|---|---|
| Un pasillo (0xA8EF) | <audio controls src="../audio/pasillo_1.mp3"></audio> |
| Un botón redondo (0xAACF) | <audio controls src="../audio/boton_1.mp3"></audio> |
| Una goma en las 1 y 2; un botón redondo en las 3 y 4 (0xA985) | <audio controls src="../audio/golpe.mp3"></audio> |
| Una diana (0xAB19) | <audio controls src="../audio/diana_1.mp3"></audio> |
| Una diana con premio (0xAC39) | <audio controls src="../audio/premio_1.mp3"></audio> |
| Un molinete (0xA8CB) | <audio controls src="../audio/molinete_1.mp3"></audio> |

| Los golpes, en las pantallas 3 y 4 | |
|---|---|
| Un pasillo (0xAA32) | <audio controls src="../audio/pasillo_2.mp3"></audio> |
| Una goma (0xAA53) | <audio controls src="../audio/goma_2.mp3"></audio> |
| Una diana (0xAAAE) | <audio controls src="../audio/diana_2.mp3"></audio> |
| Una diana con premio (0xAAB2) | <audio controls src="../audio/premio_2.mp3"></audio> |
| Un molinete (0xAC67) | <audio controls src="../audio/molinete_2.mp3"></audio> |
| Una anilla, con la puerta ya abierta (0xABA0) | <audio controls src="../audio/anilla.mp3"></audio> |
| Una anilla abre la puerta (0xAB64) | <audio controls src="../audio/abre_puerta.mp3"></audio> |
| Las cuatro dianas de la pantalla 4 (0xAAF4) | <audio controls src="../audio/cuatro_dianas.mp3"></audio> |

| Los mandos | |
|---|---|
| El muelle, apretado del todo (0xA902) | <audio controls src="../audio/muelle.mp3"></audio> |
| Un flipper (0xAA25) | <audio controls src="../audio/flipper.mp3"></audio> |

| Las frutas | |
|---|---|
| Las frutas girando (0xAC9D) | <audio controls src="../audio/gira_fruta.mp3"></audio> |
| Se para en campana (0xA9E4) | <audio controls src="../audio/campana.mp3"></audio> |
| Se para en cereza (0xA9D4) | <audio controls src="../audio/cereza.mp3"></audio> |
| Se para en berenjena (0xABB3) | <audio controls src="../audio/berenjena.mp3"></audio> |
| Tres campanas (0xA958) | <audio controls src="../audio/campanas.mp3"></audio> |
| Tres cerezas (0xA9F4) | <audio controls src="../audio/cerezas.mp3"></audio> |
| Tres berenjenas (0xABE2) | <audio controls src="../audio/berenjenas.mp3"></audio> |

| Los hoyos y los canales | |
|---|---|
| Un hoyo suelta la bola (0xA99B) | <audio controls src="../audio/lanza.mp3"></audio> |
| El paso tira la bola hacia abajo (0xAC11) | <audio controls src="../audio/tira_abajo.mp3"></audio> |
| La bola ha pasado por debajo del hoyo de la izquierda de la pantalla 4 (0xAAB6) | <audio controls src="../audio/aviso.mp3"></audio> |
| Sube por el canal (0xABC6) | <audio controls src="../audio/canal.mp3"></audio> |
| Baja por el pasillo de la izquierda de la pantalla 2 (0xABD4) | <audio controls src="../audio/curva.mp3"></audio> |

| La partida | |
|---|---|
| Una bola más (0xACFB) | <audio controls src="../audio/bola_mas.mp3"></audio> |
| La cuenta del bono (0xACC0) | <audio controls src="../audio/bono.mp3"></audio> |
| GAME OVER (0xAD38) | <audio controls src="../audio/game_over.mp3"></audio> |

Los tres que duran mientras dura la cosa (molinetes, frutas y aviso) y la cuenta del bono no acaban solos; aquí van unos segundos. El del molinete se alarga según se frena, y aquí va a una velocidad fija. El del muelle es más corto si se aprieta menos.

## Cómo se escribe

Cada sonido es una lista de órdenes de un byte (`toca`, 0xA710):

| | |
|---|---|
| 00-1F | esperar esos cuadros; 1F, los que haya puesto el juego |
| 20-2F | escribir en ese registro del PSG el byte siguiente |
| 30-32 | subir o bajar el volumen de una voz |
| 33 | saltar a otra parte |
| 34, 35 | llamar a otra lista y volver |
| 36, 37 | repetir un trozo |
| 38, 3A, 3C | subir o bajar el tono de una voz |
| 3D | el final |
| 40-FF | una nota: los dos bits altos dicen la voz |

Cada uno tiene una importancia (`t_importancia`, 0xA6EF). Uno nuevo solo calla al que suena si importa lo mismo o más. El aviso del canal es el que menos importa.

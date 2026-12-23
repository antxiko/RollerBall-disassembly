# Por dentro

## Rehacer la ROM

La imagen no se distribuye. Con la tuya en la raíz como `rollerball.rom` (sha1 `44baa180f6c9e0f140ac1f0afae75c412cb06b9e`, 16.384 bytes):

    make comprueba    # el sha256 del volcado
    make              # trazado, listado, reensamblado byte a byte y comprobaciones
    make test         # las pruebas (las del juego necesitan PIL, numpy y una BIOS de MSX1 con su BASIC)
    make imagenes     # las imágenes de la web (necesita PIL y numpy)
    make gif          # los GIF (también la BIOS)
    make musica       # los MP3 (necesita lameenc y la BIOS)
    make web          # las páginas, con Jekyll

`make verify` reensambla el listado con pasmo y lo compara con la ROM. `make sanity` comprueba lo que el reensamblado no ve: que ningún dato se lee como código y que no queda un byte sin asignar.

## Las cifras

| | |
|---|---|
| bytes de código | 8.083 |
| bytes de datos, con nombre | 8.301 |
| bytes sin identificar | 0 |
| instrucciones | 4.387 |
| instrucciones comentadas | 2.097 (47,8 %) |
| rutinas y etiquetas | 529 |

## La memoria

La ROM ocupa de 0x8000 a 0xBFFF.

| dirección | qué hay |
|---|---|
| 0xC800, 0xC900 | los cuadrados, byte bajo y byte alto |
| 0xCA00, 0xCB00 | arcotangentes y senos |
| 0xCC00 | las cuentas de los choques |
| 0xCCAE | el borde de la bola, corrido de 0 a 7 puntos |
| 0xCD3E | los dos flippers de la pantalla |
| 0xCD5B, 0xCDD9 | las 21 posturas del izquierdo y del derecho |
| 0xCE57 | los 256 dibujos de casilla |
| 0xD657 | el mapa de los choques: 96 filas de 32 casillas |
| 0xE264, 0xE266 | la columna y el alto de la bola; 0xE267 y 0xE269, su velocidad |
| 0xE26E | 0, partida; 0xFF, demostración |
| 0xE29A, 0xE29D | los puntos de los dos jugadores |
| 0xE2EC | los relojes |
| 0xE3AB | la mesa que se ve |
| 0xEEAB | el sonido |

## La mesa

Son 86 filas de 18 casillas en 763 bytes (`mesa`, 0xB6B8): un 0 lleva detrás cuántos huecos seguidos hay, y un 1 es un hueco solo. Encima se pintan los letreros, los botones y las dianas. Los 32 sprites están en una lista con su sitio en la mesa entera (`sprites_mesa`, 0xA478); al correr la pantalla se recalcula el alto de todos.

![las casillas](../imagenes/casillas.png)

![los sprites](../imagenes/sprites.png)

*Las 256 casillas y los 32 dibujos de sprite, con el orden del cartucho.*

## Las zonas

Un pasillo o un hoyo no es una casilla, sino un rectángulo. Cada pantalla tiene una lista de bandas de alto, y cada banda, sus columnas con la rutina que toca (`t_zonas`, 0x8C9E). `una_vez` (0x8194) hace que la rutina solo se ejecute al entrar: si en el paso anterior la bola ya estaba en una zona, quita de la pila su dirección de vuelta y sale por ella.

## Los relojes

Todo lo que dura un rato (un botón encendido, un molinete, las frutas, el parpadeo del marcador) es uno de los 22 relojes de `relojes` (0x92D7). Cada cuadro baja uno, y se llama a su rutina con lo que queda.

## Saltar al medio de una instrucción

El programa ahorra bytes entrando en medio de otras instrucciones. En 0x9222 hay esto:

    9222  inc c
    9223  dec c
    9224  jr nz,9228
    9226  dec (hl)
    9227  cp 34h

El segundo byte de `cp 34h` es 0x34, que solo es `inc (hl)`. Si se llega desde arriba, se resta uno y el `cp` no hace nada útil; si se salta a 0x9228, se suma. Hay trece sitios así, señalados en el listado.

## Las herramientas

| | |
|---|---|
| `tools/z80run.py`, `ciclos.py`, `cartucho_run.py` | un Z80 con sus ciclos, y el MSX alrededor |
| `tools/fisica.py` | un paso de la bola, sin ejecutar el cartucho |
| `tools/pantallas.py` | el título y la mesa, montados desde la ROM; las pruebas los comparan con la VRAM y dan cero diferencias |
| `tools/partida.py`, `escenas.py` | el jugador y los GIF |
| `tools/sonidos.py`, `psg_sintesis.py` | los MP3 |

Los GIF van al ritmo del MSX según los ciclos de cada instrucción. En PRO, con siete pasos, al cartucho no siempre le da tiempo: en diez segundos se come unos 55 cuadros de 600.

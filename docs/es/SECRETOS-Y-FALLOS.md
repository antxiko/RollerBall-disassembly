# Secretos y fallos

## La trampa contra las copias

Un cartucho copiado a la RAM del ordenador deja de funcionar bien, a propósito.

Al preparar la mesa, el programa recorre una lista de casillas y las escribe en la memoria (`mesa_clave`, 0xA184). Dos de esas direcciones no son de la mesa: son **del propio programa**, 0x9B1D y 0x9BA5. En un cartucho no pasa nada, porque la ROM no se puede escribir. En una copia en RAM, esos dos bytes cambian el código:

| | era | queda |
|---|---|---|
| 0x9B1D, al leer un flipper | `jr z` | `cp`: siempre sigue por el camino de la demostración, y **los flippers se mueven solos** |
| 0x9BA5, al leer un botón | `jr nz` | `jr`: el botón nunca cuenta |

Quien quitara esas dos órdenes de la lista se encontraba la segunda parte. Durante la partida, `pausa_y_copia` (0x999C) suma cuatro bytes de la lista, y si no dan 0x4C **convierte la partida en demostración**. La dirección de la lista no aparece en el programa: sale de sumar 0x07C0, que se guarda al arrancar, y 0x9DF4.

Las dos cosas están probadas ejecutando el cartucho desde RAM, tal cual y con la lista cambiada.

## CAPS calla la demostración

Con CAPS encendida, la demostración juega en silencio. Jugando no cambia nada (`suena`, 0xA65D).

## Dos fallos en los rebotes

Para saber hacia dónde mira una pared, el juego cuenta los puntos seguidos que tiene a cada lado del golpe. Ahí hay dos errores. Se notan poco, porque después se comprueba que el ángulo sea posible (`rebota`, 0x83AA).

**Lee la casilla que no es.** Al pasar a la casilla de encima o de debajo tiene que sumar o restar 32 a una dirección de dos bytes. En el byte alto pone `sbc a,a` donde haría falta `sbc a,0` (0x8715), y `adc a,a` donde haría falta `adc a,0` (0x8751). La dirección sale disparatada, y en vez de la mesa lee la BIOS del MSX, el final de la RAM o el propio cartucho. En 4.000 pasos de una partida en NOVICE le pasa en 47.

**Lee la tabla que no es.** Al buscar el ángulo de una pared recta suma un registro que a veces trae un 1 de la cuenta anterior, y lee 256 bytes más allá: en la tabla de la fuerza de los flippers (0x8377). En los mismos 4.000 pasos, 6 veces.

`tools/fisica.py` repite los dos fallos; sin ellos, la bola no va por el mismo sitio.

## Los flippers se escriben encima

Este fallo está en el cartucho, pero ahí no se ve. Al mover los flippers, el juego usa el mismo puntero (0xCCA3) para dos cosas: dónde apunta la postura de cada uno (`mueve_flippers`, 0x9075) y de qué tabla saca su dibujo (0x90FB). Si el izquierdo cambia de dibujo, el puntero se queda en la tabla, y la postura del derecho se escribe encima de los dibujos (`postura`, 0x89B9).

En la ROM esa escritura se pierde. En la RAM, no:

![los flippers, estropeados](../imagenes/flippers_ram.gif)

*La versión en disquete, sin el parche que lo arregla.*

HAL se lo encontró al meter el juego en el disquete [Hal Game Collection Vol. 2](https://antxiko.github.io/HalGameCollection2-disassembly/es/LOS-PROGRAMAS.html), de 1990. No cambió el puntero: añadió un parche que vuelve a escribir los dibujos cada vez que se colocan los flippers.

## El marcador da la vuelta

Son seis cifras y el cero fijo. Al pasar de 9.999.990 vuelve a empezar: con 9.999.500, un botón redondo deja 500.

## Letras prestadas

A la mesa le faltan dos letras para escribir GAME OVER: la M y la V. Sus sitios los ocupan una flecha de la pantalla 3 y la goma blanca de la derecha de la 2. Al acabar la partida el programa pone las letras encima (0x8F9B). La flecha pasa a ser una M, y la goma, dos V, pero no se ve, porque la partida acaba siempre en la pantalla 4 y desde ahí no se mueve.

## Restos

- Al final de la ROM, detrás de los sprites, pone **AFO** (0xBFF6). No lo lee nadie. Que sea *aho*, «tonto» en japonés, es solo una suposición.
- Dos trozos de programa a los que no llega nadie: 0x8463, de dos bytes, y 0x87D1, que habría sido otra entrada de `donde` (0x87A8).
- Dos letreros sin usar: la A y la B apagadas, sueltas (0xA270).

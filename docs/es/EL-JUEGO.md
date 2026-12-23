# El juego

Una mesa de pinball de cuatro pantallas de alto. La bola va por ella punto a punto; cuando sale por arriba o por abajo, la imagen corre veinte filas y se ve la pantalla siguiente.

![una partida](../imagenes/partida.gif)

*45 segundos de una partida en AVERAGE, desde que la bola llega arriba. La juega un programa (`tools/partida.py`) que solo pulsa las teclas de los flippers. Nada tocado en la memoria.*

## Los mandos

| | teclado | joystick |
|---|---|---|
| flipper izquierdo | ESC o TAB | botón 1 |
| flipper derecho, y el muelle | BS, SELECT o RETURN | botón 2 |
| empezar | barra espaciadora | botón 1 de cualquiera de los dos |
| parar el juego, y seguir | STOP | STOP |

Se juega con lo que se haya usado para empezar: si se pulsa la barra espaciadora, el teclado; si no, ese joystick (`botones`, 0x9B90).

## Empezar

![el título y el menú](../imagenes/titulo.gif)

En el menú, arriba y abajo eligen uno o dos jugadores, y a los lados se elige el nivel. Los cuatro niveles son la misma mesa y las mismas reglas: solo cambia cuántos pasos da la bola en cada cuadro (`mueve_bola`, 0x8071).

| nivel | pasos por cuadro |
|---|---|
| NOVICE | 3 |
| AVERAGE | 4 |
| EXPERT | 5 |
| PRO | 7 |

Cada nivel guarda su propio récord, hasta que se apaga el ordenador.

## Lanzar

![el lanzamiento](../imagenes/lanzamiento.gif)

El mando derecho aprieta el muelle: a tope, en 31 cuadros, medio segundo. Al soltarlo, la bola sube las cuatro pantallas de una vez. Si se aprieta poco no llega: con 20 cuadros vuelve a caer al muelle, y con 25 ya entra en la mesa.

![el muelle](../imagenes/muelle.png)

## Las cuatro pantallas

| | |
|---|---|
| ![pantalla 1](../imagenes/pantalla_1.png) | ![pantalla 2](../imagenes/pantalla_2.png) |
| ![pantalla 3](../imagenes/pantalla_3.png) | ![pantalla 4](../imagenes/pantalla_4.png) |

En cada una hay dos flippers, y los ocho se mueven a la vez. La bola solo se pierde por debajo de la cuarta. Qué hace cada cosa está en [La mesa](LA-MESA.html).

![los flippers](../imagenes/flippers.gif)

*Primero el izquierdo, luego el derecho y luego los dos. La bola se ha apartado para que se vean.*

## El bono

Los premios suben el bono de mil en mil, hasta 99.000. Aparte hay un multiplicador, de 1 a 9. Al perder la bola se suma el bono tantas veces como diga el multiplicador.

![la cuenta del bono](../imagenes/bono.gif)

*Aquí se ha puesto a mano el bono en 12.000 y el multiplicador en 3: son 36.000 puntos.*

Con cada bola la mesa vuelve a como estaba al principio: letras apagadas, dianas en pie, y el bono y el multiplicador a uno (`mesa_nueva`, 0xA002).

## Dos jugadores

Tres bolas cada uno. Se turnan bola a bola; si a uno ya no le quedan, sigue el otro (`fin_de_bola`, 0x8F39). El marcador del que juega parpadea.

![el final](../imagenes/game_over.gif)

*Los dos en su última bola, puesto a mano. El récord es el del jugador 2.*

## La demostración

Si en el título no se toca nada, a los 15 segundos juega solo.

![la demostración](../imagenes/demostracion.gif)

No sabe jugar: con la bola en la parte de abajo de la pantalla, cada flipper se decide a cara o cruz cada 32 a 63 pasos (`mando`, 0x9B18). Cualquier botón lleva al menú.

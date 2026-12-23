# La mesa

![la mesa entera](../imagenes/mesa.png)

*Las cuatro pantallas seguidas, a su tamaño: 176 por 688 puntos. Falta la bola.*

En los GIF de esta página la bola se ha puesto a mano delante de cada cosa, para no esperar a que llegue. Lo que pasa después lo hace el cartucho.

## Los puntos

El juego guarda los puntos divididos entre diez: el último cero está siempre pintado. Aquí van como se ven.

| | puntos | bono |
|---|---|---|
| botón redondo | 1.000 | |
| goma | 10 | |
| molinete, cada vuelta | 30 | |
| diana que se cae | 300 | ver abajo |
| diana que mueve una fruta | 300 | |
| diana verde de la pantalla 1 | 300 | 1.000 |
| diana amarilla de la pantalla 3 | de 1.000 a 10.000 | |
| A, B o C de la pantalla 1 | 500; la que completa las tres, 1.500 | 1.000 al completarlas |
| A, B o C de la pantalla 3 | 500 | |
| A, B o C de la pantalla 4 | 500 | 1.000 |
| los otros pasillos | 500 | 1.000 los dos de fuera de la pantalla 1 |
| anilla | 100 | |
| hoyo de la derecha, pantalla 1 | de 1.000 a 50.000 | 1.000 |
| hoyo de la izquierda, pantalla 4 | 3.000 | |
| tres campanas | 10.000 | 1.000, y sube el multiplicador |
| tres cerezas | 5.000 | 1.000 |

## Los botones redondos

![apagado y encendido](../imagenes/boton.png)

Hay siete. Devuelven la bola con fuerza y se encienden tres cuadros.

| | | |
|---|---|---|
| ![1](../imagenes/boton_1.gif) | ![2](../imagenes/boton_2.gif) | ![3](../imagenes/boton_3.gif) |
| ![4](../imagenes/boton_4.gif) | ![5](../imagenes/boton_5.gif) | ![6](../imagenes/boton_6.gif) |
| ![7](../imagenes/boton_7.gif) | | |

## Las gomas

![las ocho gomas](../imagenes/gomas.png)

*Arriba, en reposo; abajo, al golpearlas: tres cuadros de otro color y un poco más anchas. Son las rojas y las blancas.*

Si la bola llega despacio, una goma es una pared cualquiera.

| | | | |
|---|---|---|---|
| ![1](../imagenes/goma_1.gif) | ![2](../imagenes/goma_2.gif) | ![3](../imagenes/goma_3.gif) | ![4](../imagenes/goma_4.gif) |
| ![5](../imagenes/goma_5.gif) | ![6](../imagenes/goma_6.gif) | ![7](../imagenes/goma_7.gif) | ![8](../imagenes/goma_8.gif) |

## Los molinetes

Uno en cada pantalla. Giran hacia donde va la bola, más deprisa cuanto más corre, y se van frenando (`rel_molinete`, 0x951A).

| | | | |
|---|---|---|---|
| ![1](../imagenes/molinete_1.gif) | ![2](../imagenes/molinete_2.gif) | ![3](../imagenes/molinete_3.gif) | ![4](../imagenes/molinete_4.gif) |

Son tres dibujos distintos: ![a](../imagenes/molinete_a.gif) ![b](../imagenes/molinete_b.gif) ![c](../imagenes/molinete_c.gif)

## Pantalla 1: A, B, C y el hoyo

Pasar por los tres pasillos sube lo que vale el hoyo negro de la derecha: 1.000, 2.000, 3.000, 5.000, 10.000, 20.000, 30.000 y 50.000 (`valores_hoyo`, 0xA392).

![A, B y C](../imagenes/letras_arriba.gif)

El hoyo está cerrado. Lo abren las dos dianas blancas que tiene debajo.

![el hoyo](../imagenes/hoyo.gif)

Al llegar a 50.000, SCORE se cambia por EXTRA, y la siguiente vez que la bola entre en el hoyo da otra bola. Una como mucho por cada bola que se juega.

![la bola de más](../imagenes/extra.gif)

*El hoyo se ha puesto a mano en 30.000, con A y B ya encendidas, y se ha abierto también a mano.*

La diana verde de la derecha:

![la diana verde](../imagenes/diana_300.gif)

*El borde de la pantalla se pone verde siete cuadros. También el negro de los marcadores: es el color 0 del MSX, transparente, y deja ver el borde.*

## Pantalla 2: las frutas

![campana, cerezas y berenjena](../imagenes/frutas.png)

*La Z está en el dibujo de la berenjena. La ROM no dice por qué.*

Seis dianas a los lados, por parejas: las verdes mueven la primera ventana, las rojas la segunda y las amarillas la tercera. El borde de la pantalla se enciende de ese color. La fruta avanza entre 6 y 13 puestos en una tira de cuatro (`tiras`, 0xA408):

| ventana | tira |
|---|---|
| 1 | campana, berenjena, campana, cereza |
| 2 | cereza, campana, cereza, berenjena |
| 3 | berenjena, cereza, berenjena, campana |

Cuando se paran las tres iguales:

| | |
|---|---|
| ![campanas](../imagenes/campanas.gif) | **Tres campanas**: 10.000 puntos y sube el multiplicador |
| ![cerezas](../imagenes/cerezas.gif) | **Tres cerezas**: 5.000 puntos. El paso entre la pantalla 1 y la 2 salva la próxima bola, y el hoyo de la izquierda de la 4 lanza hacia arriba |
| ![berenjenas](../imagenes/berenjenas.gif) | **Tres berenjenas**: ningún premio. El paso tira la bola hacia abajo, y el hoyo de la izquierda también |

*Las ventanas se han dejado a mano a punto de coincidir.*

El paso, después de las cerezas y después de las berenjenas:

| | |
|---|---|
| ![el paso hacia arriba](../imagenes/paso_sube.gif) | ![el paso hacia abajo](../imagenes/paso_baja.gif) |

Con las cerezas salva una bola y se apaga. Con las berenjenas se queda así hasta que salgan cerezas o campanas, o se pierda la bola. Las campanas solo quitan el de bajar.

## Las letras y las dianas

Los pasillos con A, B y C de las pantallas 3 y 4 son los mismos: lo que se enciende en una se enciende en la otra. Las tres juntas suben el multiplicador (`zona_letra`, 0x945E).

![B, A y C](../imagenes/letras_abajo.gif)

En la pantalla 3, cada letra señala tres dianas. Con la letra encendida, cada diana que se cae da 1.000 de bono. Pasar por la letra las levanta, si ya se habían caído las tres.

| A | B | C |
|---|---|---|
| ![las de la A](../imagenes/dianas_a.gif) | ![las de la B](../imagenes/dianas_b.gif) | ![las de la C](../imagenes/dianas_c.gif) |

*Con la letra encendida a mano.*

Ahí mismo, a la izquierda, está la diana que paga cada vez mil puntos más, hasta 10.000. El marcador de debajo dice cuánto toca.

![la diana de los mil](../imagenes/diana_1000.gif)

## Pantalla 4: el hoyo, el canal y la puerta

El hoyo de la izquierda tira la bola hacia abajo. Al caer las cuatro dianas de la derecha, la lanza hacia arriba por el canal, hasta la pantalla 2. Cuando pasa por el canal, todo vuelve a como estaba.

![el hoyo de la izquierda](../imagenes/hoyo_izquierda.gif)

El de la derecha es por donde aparece cada bola: la deja en el muelle.

Las cuatro anillas amarillas (tres en la pantalla 3 y una en la 4) abren la puerta del pasillo de la C. Sin ella, la bola que baja por ahí se pierde; con ella, vuelve al flipper, y la puerta se cierra.

![la puerta](../imagenes/desvio.gif)

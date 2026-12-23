# La física

Una bola, sin decimales y sin multiplicar: el Z80 no sabe. `tools/fisica.py` hace las mismas cuentas en otro lenguaje, y las pruebas las comparan con el cartucho en 7.000 pasos de dos partidas jugadas: la bola queda siempre en el mismo sitio y con la misma velocidad.

## Las unidades

La posición se guarda en 256 partes de punto. La velocidad es un byte con signo por eje, en 64 partes de punto por paso. Un cuadro son de tres a siete pasos, según el nivel.

Rodando no pasa de 63: casi un punto por paso. Solo la superan el muelle, los lanzamientos de los hoyos y un golpe de flipper, que llegan a 127.

## Las tablas

| | |
|---|---|
| los cuadrados de 0 a 255 | se calculan al arrancar (`prepara`, 0x9E2F) |
| el ángulo de cada pendiente | 256 valores, encogidos en 33 bytes (`repite_arco`, 0x8ED8) |
| el seno | un cuarto de vuelta en 64 bytes (`cuarto_de_seno`, 0x8EF9) |

Una vuelta son 256, no 360, para que quepa en un byte. La raíz cuadrada se busca en la tabla de cuadrados, a tientas (`raiz`, 0x8DDE).

## Un paso

1. **Mover** la bola lo que diga su velocidad (`paso_avanza`, 0x809C).
2. **Buscar los contactos** (`contactos`, 0x81A1). La bola es un círculo de 9 puntos de ancho, con 20 en el borde. Se comparan con los puntos de la mesa que tiene debajo; cada grupo seguido de coincidencias es un contacto, y cuenta el de en medio.
3. **Hallar la pared** (`pared`, 0x82E8). Desde el punto tocado cuenta cuántos puntos seguidos hay a cada lado. Un escalón cada muchos puntos es una pared casi recta; cada pocos, una inclinada. De ahí sale el ángulo.
4. **Rebotar** (`rebota`, 0x83AA).
5. **Los flippers**, aparte (`flippers`, 0x87D8).
6. **La gravedad**: cada tres pasos, una unidad más hacia abajo (0x8101).

![los veinte puntos](../imagenes/bola.png)

*El borde de la bola, con el número de cada punto.*

## La mesa que se ve y la que se toca

![la mesa y el mapa de choques](../imagenes/choques.png)

*A la izquierda, lo que se ve. A la derecha, lo que nota la bola: en gris, pared; en rojo, botones; en morado, gomas; en verde, dianas que se caen; en amarillo, las demás casillas con premio.*

Son dos mapas distintos. Los letreros, las flechas y los flippers se pintan pero no están en el de los choques. Y unas casillas chocan con otra forma: los postes de los pasillos, por ejemplo, tienen la punta redondeada para que la bola no se quede encima.

## El rebote

La velocidad se parte en dos: la que va contra la pared y la que va a lo largo. La segunda se queda igual. La primera vuelve a la mitad.

| | la que va contra la pared |
|---|---|
| pared, diana | la mitad |
| botón redondo | la mitad más 42, si llegaba con 6 o más |
| goma | la mitad más 37, si llegaba con 12 o más |
| diana amarilla de la pantalla 3 | la mitad más 31 |

En los tres últimos, además, el ángulo se tuerce un poco al azar (`choca_fuerte`, 0x8585).

La bola no se queda parada: si toca un suelo casi llano a menos de 7 de velocidad, recibe un empujoncito de 3 hacia el lado que baja y 5 hacia arriba (0x8431).

## Los flippers

Cada uno pasa por 21 posturas (`prepara_posturas`, 0x8A3A), una por paso, aunque en pantalla solo se ven tres dibujos.

![los tres dibujos](../imagenes/flippers.png)

Si está quieto es una pared. Si está subiendo, a la bola se le suma un empujón de 25 a 77, mayor cuanto más lejos del eje (`fuerza_pala`, 0x8BDD). El ángulo de salida también depende de dónde le dé (`tuerce_pala`, 0x8BF6): así se apunta. Si está bajando no empuja.

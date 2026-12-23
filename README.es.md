# Roller Ball - desensamblado comentado

*(Also [in English](README.md).)*

El desensamblado comentado de **Roller Ball** (HAL Laboratory, 1984) para MSX, un cartucho de 16 KB: un pinball de cuatro pantallas de alto.

- **100 %** del binario explicado: 8.083 bytes de código y 8.301 de datos con nombre; ni un byte sin asignar.
- **47,8 %** de las instrucciones comentadas, 529 rutinas y etiquetas.
- El listado reensambla en el volcado **byte a byte** (`make verify`).
- Todo lo que hay en la mesa, con sus puntos: [LA MESA](docs/es/LA-MESA.md). Las cuentas de la bola, reproducidas paso a paso: [LA FÍSICA](docs/es/LA-FISICA.md).
- La trampa contra las copias, los dos fallos de los rebotes y otros hallazgos están en [SECRETOS Y FALLOS](docs/es/SECRETOS-Y-FALLOS.md).
- Cada imagen y cada sonido sale de leer la ROM o de ejecutarla en un Z80 escrito en Python.

La web: <https://antxiko.github.io/RollerBall-disassembly/es/>
(en inglés: <https://antxiko.github.io/RollerBall-disassembly/>).

## Rehacerlo

La imagen de la ROM no se distribuye. Pon la tuya en la raíz como `rollerball.rom` (sha1 `44baa180...`) y ejecuta `make`. Los detalles están en [POR DENTRO](docs/es/POR-DENTRO.md).

## Legal

El juego es de HAL Laboratory y de sus titulares. La licencia de `LICENSE` cubre solo las herramientas, los comentarios, el análisis y la documentación. Lee [AVISO-LEGAL.md](AVISO-LEGAL.md).

#!/usr/bin/env python3
"""EL CONTENIDO de la web de este cartucho: lo unico que es de este juego.

jekyll.py y make_web.py son la maquinaria y no llevan dentro el nombre de ningun juego: lo leen de aqui.
CODIGO y DATOS los imprime tools/presupuesto.py (make sanity); INSTRUCCIONES, COMENTARIOS y RUTINAS, tools/densidad.py.
"""

NOMBRE = "Roller Ball"
EDITOR = "HAL Laboratory"
ANIO = 1984
REPOSITORIO = "https://github.com/antxiko/RollerBall-disassembly"
SHA1 = "44baa180f6c9e0f140ac1f0afae75c412cb06b9e"          # rollerball.rom

CODIGO = 8083
DATOS = 8301
RUTINAS = 529
INSTRUCCIONES = 4387
COMENTARIOS = 2097


def densidad(idioma):
    """El porcentaje comentado, con la coma o el punto de cada idioma."""
    d = "%.1f" % (100.0 * COMENTARIOS / INSTRUCCIONES)
    return d.replace(".", ",") if idioma == "es" else d


PIE_LEGAL = {
    "es": "<em>Roller Ball</em> es un juego de HAL Laboratory de 1984 para MSX. Todos los derechos sobre el juego siguen "
          "siendo de sus titulares. Este trabajo es de preservaci&oacute;n, estudio y documentaci&oacute;n, y la imagen de la "
          "ROM no se distribuye.",
    "en": "<em>Roller Ball</em> is a 1984 HAL Laboratory game for the MSX. All rights in the game remain with their "
          "holders. This is preservation, study and documentation work, and the ROM image is not distributed.",
}

PORTADA = {
    "es": dict(
        titulo="Roller Ball - desensamblado comentado",
        claim="Un pinball de <b>cuatro pantallas de alto</b> en 16 KB. Aqu&iacute; est&aacute; la mesa entera, lo que hace cada "
              "cosa que hay en ella y la f&iacute;sica de la bola, reproducida paso a paso. Y sus secretos: <b>una trampa contra "
              "las copias que estropea el propio programa</b>, dos fallos en los rebotes y una tecla que calla la "
              "demostraci&oacute;n.",
        ficha=["HAL Laboratory - <b>(c) 1984</b>", "por <b>Satoshi Matsuoka</b>", "<b>16 KB</b>", "<b>MSX</b>",
               "Volcado <b>44baa180...</b>"],
        aviso="<b>Aqu&iacute; no hay capturas de otro emulador.</b> Cada imagen sale de <b>leer la ROM</b> o de "
              "<b>ejecutarla</b> en un Z80 escrito en Python. Donde se ha puesto la bola a mano, se dice.",
    ),
    "en": dict(
        titulo="Roller Ball - commented disassembly",
        claim="A pinball table <b>four screens tall</b> in 16 KB. Here is the whole table, what each thing on it does and the "
              "physics of the ball, reproduced step by step. And its secrets: <b>a trap against copies that writes over the "
              "program itself</b>, two bugs in the bounces and a key that silences the demo.",
        ficha=["HAL Laboratory - <b>(c) 1984</b>", "by <b>Satoshi Matsuoka</b>", "<b>16 KB</b>", "<b>MSX</b>",
               "Dump <b>44baa180...</b>"],
        aviso="<b>There are no screenshots from another emulator here.</b> Every picture comes from <b>reading the ROM</b> or "
              "<b>running it</b> on a Z80 written in Python. Where the ball has been placed by hand, it says so.",
    ),
}

PAGINAS = [
    [("THE-GAME.html", "EL-JUEGO.html", "The game", "El juego",
      "the controls, the levels, the launch and the bonus", "los mandos, los niveles, el lanzamiento y el bono"),
     ("THE-TABLE.html", "LA-MESA.html", "The table", "La mesa",
      "everything on it, one by one, with its points", "todo lo que hay en ella, una cosa tras otra, con sus puntos"),
     ("THE-TEXTS.html", "LOS-TEXTOS.html", "The texts", "Los textos",
      "everything it writes, and the names", "todo lo que escribe, traducido, y los nombres"),
     ("THE-SOUND.html", "EL-SONIDO.html", "The sound", "El sonido",
      "the 31 sounds, in MP3", "los 31 sonidos, en MP3")],
    [("SECRETS-AND-BUGS.html", "SECRETOS-Y-FALLOS.html", "Secrets and bugs", "Secretos y fallos",
      "the trap against copies, the bounces that read the wrong place and what was left over",
      "la trampa contra las copias, los rebotes que leen donde no es y lo que se qued&oacute; dentro")],
    [("THE-PHYSICS.html", "LA-FISICA.html", "The physics", "La f&iacute;sica",
      "how the ball finds the wall, bounces and gets hit by a flipper",
      "c&oacute;mo encuentra la bola la pared, rebota y la golpea un flipper"),
     ("UNDER-THE-HOOD.html", "POR-DENTRO.html", "Under the hood", "Por dentro",
      "rebuilding the ROM, the memory, the table in 763 bytes and the tools",
      "rehacer la ROM, la memoria, la mesa en 763 bytes y las herramientas")],
]

VIEJAS = {}

LOGOTIPO = "titulo.png"

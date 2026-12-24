#!/usr/bin/env python3
"""EL CONTENIDO de la web de este juego: lo unico que es de este juego. Las cifras las comprueba tests/test_web.py."""

NOMBRE = 'Alpha Roid'
EDITOR = 'Pony Canyon'
ANIO = 1986
REPOSITORIO = 'https://github.com/antxiko/AlphaRoid-disassembly'
SHA1 = '97e7d0ee40c7d6ce1a8edf7b06e5014e6745cfda'
TAM = 32768
CODIGO = 17015
DATOS = 15753
RUTINAS = 778
INSTRUCCIONES = 8964
COMENTARIOS = 4593


def densidad(idioma):
    """El porcentaje comentado, con la coma o el punto de cada idioma."""
    d = "%.1f" % (100.0 * COMENTARIOS / INSTRUCCIONES)
    return d.replace(".", ",") if idioma == "es" else d


PIE_LEGAL = {'es': '<em>Alpha Roid</em> es un juego de Pony Canyon de 1986 para MSX. Todos los derechos sobre el juego siguen siendo de sus '
       'titulares. Este trabajo es de preservaci&oacute;n, estudio y documentaci&oacute;n, y la imagen del original no se '
       'distribuye.',
 'en': '<em>Alpha Roid</em> is a 1986 Pony Canyon game for the MSX. All rights in the game remain with their holders. This is '
       'preservation, study and documentation work, and the image of the original is not distributed.'}

PORTADA = {'es': {'titulo': 'Alpha Roid - desensamblado comentado',
        'claim': 'Un robot que vuela y dispara, y que al entrar en una base <b>pelea cuerpo a cuerpo</b>. Aqu&iacute; '
                 'est&aacute;n las ocho rondas enteras, los diez objetos y la partida completa hasta el final. Y sus secretos: '
                 '<b>seis combinaciones de teclas</b> para ser invulnerable, llenarte de armas o saltar de ronda, y <b>una forma '
                 'de seguir la partida</b> que el juego no cuenta.',
        'ficha': ['Pony Canyon - <b>1986</b>',
                  'por <b>Satoru Miki</b> y <b>Hiroyuki Fujiwara</b>',
                  '<b>32 KB</b>',
                  '<b>MSX</b>',
                  'Volcado <b>97e7d0ee...</b>'],
        'aviso': '<b>Aqu&iacute; no hay capturas de otro emulador.</b> Cada imagen sale de <b>leer la ROM</b> o de '
                 '<b>ejecutarla</b> en un emulador nuestro. Donde hemos tocado algo para ense&ntilde;arlo, est&aacute; dicho.'},
 'en': {'titulo': 'Alpha Roid - commented disassembly',
        'claim': 'A robot that flies and shoots, and on entering a base <b>fights hand to hand</b>. Here are the eight rounds '
                 'whole, the ten items and the complete game to the end. And its secrets: <b>six key combinations</b> to be '
                 'invulnerable, load up with weapons or skip a round, and <b>a way to carry on the game</b> that it never '
                 'mentions.',
        'ficha': ['Pony Canyon - <b>1986</b>',
                  'by <b>Satoru Miki</b> and <b>Hiroyuki Fujiwara</b>',
                  '<b>32 KB</b>',
                  '<b>MSX</b>',
                  'Dump <b>97e7d0ee...</b>'],
        'aviso': '<b>There are no screenshots from another emulator here.</b> Every picture comes from <b>reading the ROM</b> or '
                 '<b>running it</b> on an emulator of ours. Where we changed something to show it, it says so.'}}

PAGINAS = [[('THE-GAME.html',
   'EL-JUEGO.html',
   'The game',
   'El juego',
   'the flight, the bases, the controls and the ending',
   'el vuelo, las bases, los controles y el final'),
  ('THE-ROUNDS.html', 'LAS-RONDAS.html', 'The rounds', 'Las rondas', 'all eight, drawn whole', 'las ocho, dibujadas enteras'),
  ('THE-ENEMIES.html',
   'LOS-ENEMIGOS.html',
   'The enemies',
   'Los enemigos',
   'the twenty kinds that fly',
   'las veinte especies que vuelan'),
  ('THE-FIGHT.html',
   'LA-PELEA.html',
   'The fight',
   'La pelea',
   'the blows, the opponents and the last one',
   'los golpes, los contrarios y el &uacute;ltimo'),
  ('THE-ITEMS.html',
   'LOS-OBJETOS.html',
   'The items',
   'Los objetos',
   'the ten of them, and exactly what they do',
   'los diez, y qu&eacute; hacen exactamente'),
  ('THE-PICTURES.html',
   'LOS-DIBUJOS.html',
   'The pictures',
   'Los dibujos',
   'the title, the landscapes and the robot',
   'la portada, los paisajes y el robot'),
  ('THE-SOUND.html',
   'EL-SONIDO.html',
   'The sound',
   'El sonido',
   'the five tunes and the effects, in MP3',
   'las cinco m&uacute;sicas y los efectos, en MP3'),
  ('THE-TEXTS.html', 'LOS-TEXTOS.html', 'The texts', 'Los textos', 'all of them, translated', 'todos, traducidos')],
 [('SECRETS-AND-BUGS.html',
   'SECRETOS-Y-FALLOS.html',
   'Secrets and bugs',
   'Secretos y fallos',
   'the hidden keys, the stars made of program, the bugs and the other copies',
   'las teclas escondidas, las estrellas hechas de programa, los fallos y las otras copias')],
 [('UNDER-THE-HOOD.html',
   'POR-DENTRO.html',
   'Under the hood',
   'Por dentro',
   'rebuilding the ROM, the figures and the memory',
   'rehacer la ROM, las cifras y la memoria')]]

VIEJAS = {}

LOGOTIPO = 'portada.png'

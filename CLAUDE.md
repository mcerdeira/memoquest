# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project
Este  es un juego 2D que se llama memoquest, la idea es que sea un memotest dungeon crawler.

## Gameplay
El tablero es de 5 x 5 tarjetas cuadradas. Cuando se arma el tablero vemos una animacion poniendo las tarjetas (muy velozmente) pero que nos deja ver a groso modo donde están las cosas.
Luego, jugamos como cualquier memo test levantando de a pares. Nosotros tenemos 5 de vida y tenemos que destapar todo el tablero intentando no morir.
Los tableros tienen que estar armados al azar, de forma tal que sean posibles de ganar (idealmente) pero tambien que si hacemos cualquier cosa perdamos.
Solo tiene que haber 1 pareja de Dragones, el resto de los enemigos puede haber más parejas o incluso no estar en parejas y al menos tiene que haber 1 tarjeta de cada cosa.

## Tarjetas
- Enemigos
  - Slime (1 de vida)
  - Rata (2 de vida)
  - Ogro (3 de vida)
  - Dragon (5 de vida)
  - Mímico (2 de vida, desde el piso 6)
  - Fantasma (1 de vida, desde el piso 11)
  - Bruja (3 de vida, desde el piso 16)
  - Nigromante (4 de vida, desde el piso 21)
- Espada
- Pocion
- Escudo

## Reglas
El daño que hace un enemigo es igual a su vida. Todo daño consume primero la vida extra (escudos) y después la vida.

### Con enemigo
- Enemigo + espada: lo matás, te quita de vida lo que él tiene de vida y suelta oro (2 monedas por cada punto de vida del enemigo).
- Enemigo + escudo: el escudo frena 1 de daño, recibís el resto y el enemigo se va. No da oro.
- Enemigo + poción: te pega y se va; si sobrevivís al golpe, la poción te devuelve la vida que te sacó (la vida extra gastada no vuelve). No da oro.
- Enemigo + oro: roba esa carta de oro y se va, sin daño. El oro que ya tenías juntado no se pierde.
- Enemigo + enemigo: te atacan los dos y se vuelven a tapar. Si sobrevivís, se aplica el efecto de cada uno que atacó.

Salvo en enemigo + enemigo, las dos cartas salen del tablero.

### Con espada fuerte
Las espadas fuertes se acumulan, y cada una se gasta al matar a un enemigo sin que llegue a pegarte (da el oro de matarlo).
- Enemigo + espada: lo matás sin recibir daño.
- Enemigo + poción: lo matás sin recibir daño y la poción te cura lo que te habría sacado (hasta el máximo de vida).
- Enemigo + enemigo: cada espada fuerte mata a uno, empezando por el más peligroso. El que queda vivo ataca normalmente.
- Con escudo u oro no se usa.

### Con dragón dormido
El dragón está dormido la primera vez que se levanta. Si vuelve a taparse, queda despierto.
- Dragón dormido + espada: lo matás sin recibir daño y sin gastar espada fuerte. Da oro.
- Dragón dormido + escudo, poción u oro: no pasa nada, conservás la carta.
- Dragón dormido + enemigo: el dragón no ataca, el otro sí (si está despierto).

### Sin enemigo
- Espada + espada: +1 espada fuerte.
- Escudo + escudo: +3 de vida extra, que se consume antes que la vida y no se puede curar.
- Poción + poción: curación full.
- Oro + oro: se triplica (x3). Cada carta vale 10, así que la pareja da 60.
- Cualquier otra combinación (espada, escudo, poción u oro distintos): no pasa nada.

* no pasa nada lo que hace es que veamos las tarjetas, y vuelvan a darse vuelta.

### Tienda
Se paga con oro y se puede usar en cualquier momento del turno. Cada precio sube con cada uso, durante toda la partida.
- Poción: cura 1 de vida. Cuesta 30 y sube de a 30. No se puede comprar con la vida llena.
- Ojo: espía una carta y la vuelve a tapar. Cuesta 20 y sube de a 20. Se cobra al elegir la carta (otro click en el ojo lo cancela gratis). No cuenta como levantarla: no activa efectos ni despierta al dragón.

### Amuletos
Al salir de los pisos 5, 10, 15, 20 y 25 (ganando o huyendo) aparece un mercader que ofrece 2 amuletos al azar entre los que todavía te sirven. Se pueden comprar los dos si alcanza el oro. El precio es un valor fijo multiplicado por el número de piso. Se representan como collares, cada uno con su cadena y su dije.
- Vida (60 x piso): si morís, revivís con la mitad de la vida máxima (redondeada para arriba) y la jugada sigue. Se gasta al usarse y se puede volver a comprar.
- Visión (80 x piso): las cartas de enemigos tapadas tienen el dorso rojo.
- Codicioso (40 x piso): los enemigos que matás dan el doble de oro.
- Espinas (60 x piso): el primer golpe de cada piso no hace daño ni gasta escudos. Si te atacan dos, frena al más fuerte.
- Herrero (100 x piso): +1 espada fuerte al empezar cada piso.
- Memoria (40 x piso): al repartir, los enemigos muestran su cara real en vez de la calavera.
- Corazón (50 x piso): +1 de vida máxima (y +1 de vida). Se puede comprar hasta 3 veces.

### Log del turno
Los mensajes de la derecha se acumulan durante el turno (el último resaltado, los anteriores apagados) y se borran al levantar la primera carta del turno siguiente. Si no entran, se van los más viejos.

### Fin del tablero
- Ganás el piso cuando no quedan enemigos, aunque sobren cartas.
- Si te quedás sin vida, perdés y la partida vuelve a empezar desde el piso 1, sin oro.
- El juego nunca se resuelve solo: mientras queden enemigos hay que seguir destapando y te atacan normalmente, aunque ya no tengas con qué defenderte.
- Último enemigo: si es la única carta que queda no hay con qué hacer pareja, así que al destaparlo ataca solo y se va (la espada fuerte lo mata antes; un dragón dormido se tapa y queda despierto).
- Huir: hay 3 huidas para toda la partida. Cada una baja al piso siguiente sin premio y sin otro costo. Se puede usar en cualquier momento del turno. Sin huidas no se puede huir, y del último piso tampoco.
- Final: el juego termina al limpiar el piso 30 (`Global.LAST_FLOOR`). En vez de premio sale la pantalla "SOS EL MEMOQUEST" (`Ending.tscn`) con las estadísticas de la partida (`Global.stats`), y un click empieza otra.
- Premio: si limpiás el piso (no quedan enemigos) elegís 1 de 2 premios al azar, siempre distintos:
  - Oro: 50 + 10 por número de piso (60 en el piso 1, 70 en el 2...).
  - +3 escudos de vida extra.
  - +1 espada fuerte.
  - Curación completa (no aparece con la vida llena).
- Entre pisos se conservan la vida, la vida extra, las espadas fuertes, las huidas, el oro y los precios de la tienda.

## Efectos de enemigos
- Slime: niguno
- Rata: se cambian de lugar con otras cartas al azar, nunca con otra rata (si solo quedan ratas, no se mueven).
- Ogro: si existen escudos en alguna de las tarjetas aun no dadas vueltas, toma una al azar, la da vuelta y la destruye.
- Dragon: esta dormido la primera vez, la segunda se despierta.
- Mímico: en el reparto y al levantarlo parece oro (también con el ojo). Se descubre al resolver la pareja y desde ahí se lo ve como es. Los amuletos de visión y de memoria lo delatan desde el principio.
- Fantasma: su golpe atraviesa los escudos, tanto la vida extra como la carta de escudo.
- Bruja: convierte una poción tapada al azar en un slime (se ve cuál).
- Nigromante: revive en su lugar al último enemigo que salió del tablero, tapado. Una vez por piso y nunca a un dragón.

Desde el piso en que aparece, hay al menos uno de cada especial por tablero. Ocupan el lugar de otros enemigos: no aumentan la cantidad total.

## Running / editing

- Open the project in the Godot editor: `godot -e --path .` (or just open `project.godot` with the Godot 4.7 editor).
- Run the game headless from the CLI: `godot --path .`
- The main scene is set via `run/main_scene` in `project.godot` (currently `scenes/Main.tscn`, que carga el nivel actual de `Global.levels`).
- Controles: flechas o WASD para moverse/rotar, `Z` para agarrar/soltar el candelabro, `R` para reiniciar el nivel (acciones `move_*`, `grab` y `restart` en el Input Map). También hay un botón "REINICIAR" en el panel izquierdo, que pide un segundo click para confirmar.
- There is no automated test suite, linter, or CI config in this repo — verify changes by running the game in the editor. Para chequear errores de parseo sin abrir el editor: `godot --headless --path . --import`.
- `.godot/` is the editor's generated cache (gitignored) — never hand-edit files there.

## Architecture

### Global autoload (`global_scripts/Global.gd`)
Existen scripts globales en la carpeta global_scripts que son Global y Music. Music tiene todo lo relativo a reproducir musica en el juego, Global tiene el metodo para reproducir SFX.
Global ademas guarda todo tipo de estados y de enums del juego. Mi estilo de hacer juegos en Godot hace uso fuerte de variables globales.

Global contiene: `CELL` (32), `MOVE_TIME` / `ROTATE_TIME` (0.5s), el enum `Dir` (RIGHT, DOWN, LEFT, UP) y helpers
(`dir_vector`, `dir_angle`, `is_opposite`, `cell_to_pos`, `pos_to_cell`), las capas de fisica (`LAYER_*`), la lista
de niveles `levels` (se arma sola desde `LEVELS_DIR`) + `current_level`, y referencias a `main`, `level` y `player` (cada objeto se registra solo en su `_ready`).
`Global.next_level()` avanza al siguiente nivel (al terminar el ultimo vuelve al primero) y `Global.restart_level()` reinicia.

### Estructura de carpetas
- `scenes/` una escena por objeto: `Main`, `Player`, `Candle`, `Drip`, `Door`, `Wall`.
- `scenes/levels/` los niveles (`Level1.tscn`, ...). Se cargan solos: `Global.load_levels()` lista todos los `.tscn` de la carpeta y los ordena por nombre en orden natural (`Level2` antes que `Level10`). Para agregar un nivel solo hay que guardar la escena ahi.
- `scripts/` los scripts de cada escena, con el mismo nombre que la escena (`Player.gd`, `Candle.gd`, ...). `Level.gd` es el script comun a todos los niveles.
- `global_scripts/` autoloads (`Global`, `Music`).
- `sprites/<entidad>/` los png (ver skill art-maker). `sprites/examples` y `sprites/color-palette` son referencia de estilo.
- `tilesets/Dungeon.tres` tileset del piso (solo visual, sin colision).


### Nodos y escenas
El estilo general es crear una escena por objeto (Player, Enemy, Block) con un script con el mismo nombre en el root de ese nodo, por ejemplo:

 * Player.tscn
   * collider (collition shape)
   * Player.gd (script)
   * pivot (Node2D que rota al girar)
     * sprite (animatedsprite)

Salvo las señales que se conectan desde el editor para tener eventos, no se usa otro tipo de señales prevaleciendo siempre el uso de llamar a funciones dentro de objetos, por ejemplo enemy.kill()

- Animar las tarjetitas cuando se dan vuelta, cuando se mueven, cuando ponemos el mouse encima.
- Siempre que hay un sprite, usar un AnimatedSprite
- Siempre usar nombres con la primera letra en mayuscula para las escenas
- Siempre usar el mismo nombre de la escena para el script principal de la misma
- Usar sfx tipo 8 bits y musica acorde (8 bits y que sea oscura, dungeonica)

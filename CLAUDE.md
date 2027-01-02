# TabernaGame

Juego ligero de gestionar un local, para móvil, en Godot 4.7 y GDScript. El primero es una taberna.
Las mismas mecánicas deben servir para otro juego (supermercado, gremio de fantasía, spa) cambiando solo la skin.
De `../incremental-base` solo toma la arquitectura de skins. No es un juego incremental: sin reinicios.
Aquel proyecto está terminado y no se toca desde aquí.

Qué está decidido y qué no: `docs/DISENO.md`. No programar mecánicas que sigan abiertas.

## Cómo trabajar

- Responder en español, frases cortas y directas.
- Avanzar por secciones pequeñas. El usuario prueba cada una antes de seguir.
- Explicar lo justo para que el usuario entienda el código: está retomando la programación.
- Commit solo cuando el usuario lo pida.

## Las piezas

| Carpeta | Qué es | Qué no puede hacer |
|---|---|---|
| `core/` | Motor: simulación, dinero, guardado | Dibujar, o nombrar cervezas, tabernas ni ninguna skin |
| `rules/` | Números: precios, tiempos, qué se produce dónde | Contener textos visibles o imágenes |
| `skins/` | Apariencia: textos, nombres, colores, imágenes, sonidos | Contener precios, reglas o código |
| `ui/` | Pantallas, marcadores y toques | Decidir reglas |
| `world/` | El local en 3D. Mira lo que pasa en `core/day.gd` y lo dibuja con la skin | Decidir reglas |

## Reglas

- Ids neutros: `product_1`, `station_1`, `worker_1`. La skin dice que `product_1` es «Jarra de cerveza».
  Lo mismo en el código: `customer`, `station`, `product`. Nunca `beer` ni `tavern`.
- Los `id` no se cambian tras publicar: los usará la partida guardada.
- Algo nuevo en `rules/rules.json` necesita nombre en cada skin y traducción en cada `lang/`. Las pruebas lo exigen.
- Diferencia con incremental-base: allí los precios van en la skin. Aquí no, para equilibrar una sola vez.
- Ningún texto visible ni precio escrito en el código.
- La skin puede traer imágenes y modelos. Nunca scripts.
- Lo que falte en la skin se ve como una caja: se puede jugar con una skin a medias.
- En `models`, de `skin.json`, cada cosa es una lista de piezas. Los personajes de una skin comparten esqueleto y animaciones.
- En `characters`, `grips` es cómo se lleva algo (`tray`, `arms`, `hand`): la postura y el hueso al que va pegado. Si hace falta colocarlo distinto, un modelo solo para eso: `product_1_hand`, `supply_3_arms`.
  `consuming` es cómo se toma cada producto: uno nuevo necesita su línea. `workers` alterna hombre y mujer, igual que `worker_names`.
- `player` es el jugador y `player_2`, cómo viste en el segundo local (`GameSkin.player_file`). Un producto puede verse distinto en la mesa: `product_3_table`.
- `GameState.manager_color` es el color que ha elegido el jugador. Los que hay, en `player_colors`, de `skin.json` (el primero es el del modelo), y qué casillas de la paleta tiñen, en `player_dye`. Se eligen en `ui/colors_panel.gd`.
- `crier`, en `characters`, es el pregonero: solo sale en fotos (`Photos.crier`), con `crier_hand` en la mano.
- `innkeeper`, `boss`, `crier`, `waiter_*`, `waitress_*` y `moves.gltf` (llevar, sentarse, beber y comer) son propios, con piezas de KayKit y los colores de `people_texture`.
- Los modelos salen de los zip de KayKit. Copiar solo los que se usan, con su `.bin` y su textura, y apuntarlos en `skins/tavern/CREDITS.md`.
- `core/game_state.gd` es la partida: dinero, día y edificio. Compra y se guarda. Al cargar se valida todo.
- `Employee.SPEED` es una habilidad, pero no un trabajo: para recorrer trabajos, `employee.jobs()`, no `skills.keys()`. En `employee.forbidden` están los que no puede hacer; se cambian con `cycle_job`.
- `core/save_slots.gd` son los tres huecos de partida. El 1 es el archivo de siempre.
- `core/settings.gd` guarda lo que vale para todas las partidas: el idioma, los volúmenes, la vibración y la velocidad (`Engine.time_scale`, solo durante la jornada). Lo que escriba textos una sola vez, al crearse, no cambiará de idioma: escribirlos al abrir.
- `ui/menu_screen.tscn` es el menú inicial: del estudio se va a él, y de él a `ui/main.tscn`. Su portada la monta `world/menu_stage.gd` con `menu`, de `skin.json`.
- `ui/sign_menu.gd` es la base de los menús de madera que paran el juego: la pausa y `ui/slots_panel.gd`, las partidas. Las banderas de los idiomas, en `ui/icons/flags/<id>.svg`.
- `ui/game_audio.gd` es la música y los efectos: `GameAudio.play("coin")`, `music("day")` y `loops`, lo que suena sin parar. Los botones suenan solos; para otro sonido, `set_meta(GameAudio.SOUND, "paper")`. Qué archivo suena, en `sounds` y `music`, de `skin.json`. Un puesto nuevo necesita `work_<puesto>`, y un trabajo que sirve, `serve_<trabajo>`.
- `ui/vibration.gd` es la vibración: `Vibration.play("level_up")`, `"expand"` y `"guest"`. Solo en momentos especiales. Se quita en los ajustes. En Android pide `permissions/vibrate`.
- En una lista que se desliza, los botones que la rehacen se conectan con `CONNECT_DEFERRED`: si no, se queda enganchada al dedo.
- `ui/day_clock.gd` es el reloj del día: un disco que gira, con el sol y la luna. Sus colores, `sky_day`, `sun`..., puede cambiarlos la skin.
- `ui/pause_panel.gd` es la pausa y los ajustes. `Day.is_cut` es que se ha cerrado antes de tiempo.
- `core/opinion.gd` calcula la satisfacción, la reputación, la propina y lo que se cobra según la calidad. Los pesos van en `opinion`, en `rules.json`.
- Un mueble con `cost` sale en la tienda, y con `decor` suma ambiente. Basta con añadirlo a `furniture` y a las skins.
- `core/employee.gd` es un contratado (se guarda) y `core/worker.gd`, quien se mueve en la jornada. Cada trabajo, en `core/job.gd`; sus números, en `jobs` y `staff`.
- `ui/board_panel.gd` es el tablón: cada papel lleva a una pantalla. Su sitio en el local, en `board`, en `sites`.
- `ui/fame_sign.gd` es la tabla del tablón con el nivel y la barra de fama. `ui/guide_arrow.gd`, la flecha que enseña qué tocar, y `ui/first_steps.gd`, la que enseña a servir: qué señala lo dice `goal()`.
  Lo que se enseña lleva `guide` en `rules.json` (un producto o un puesto), y `GameState.learned` guarda lo que el jugador ya ha servido.
- `ui/story.gd` cuenta el principio, la mudanza y el final, en escenas. Las monta `world/story_stage.gd` con `intro`, `move` y `ending`, de `skin.json`: `pieces`, `sets` (grupos de piezas que solo salen en las escenas que los piden), `people` (`player` y los que llevan `worker` son los de la partida; con `site`, el jugador como vestía en ese local) y `scenes`, con su cámara, su luz, su cielo (`background`) y lo que hace cada uno. Con `card`, acaba con el «Fin». `GameState.is_intro_seen`, `is_move_seen` e `is_ending_seen` son que ya se han visto.
  Una escena solo dice lo que cambia: quien no se va con `gone` sigue ahí en la siguiente. Hay que verlas en orden.
- Un mueble con `final` es un premio: solo está en la tienda tras el encargo final (`GameState.is_earned`). Con `noble`, sus asientos son para un noble (`nobles`, en `rules.json`) o para el jugador (`Day.send_to_seat`), y no cuentan en `seat_count`.
- Si la skin tiene el modelo `<mueble>_spot`, es el de los asientos de ese mueble.
- La pantalla solo se queda encendida durante la jornada: `_keep_awake`, en `ui/main.gd`. `keep_screen_on`, en `project.godot`, va quitado.
- `tools/models/` son los programas de Python que hacen los modelos propios. Se retocan ahí y se lanzan otra vez; nunca a mano en el `.gltf`.
- La letra de los títulos y los botones es `title_font`, de `skin.json`: una lista, y lo que falte a una lo pone la siguiente. Un título nuevo se marca con `GameTheme.make_title`. Lo que se lee, con la letra de siempre.
- Colores y cajas de la interfaz, en `ui/game_theme.gd`: `screen` para lo oscuro y `paper` para los papeles. Las hojas viejas y las
  tablas se dibujan solas en `paper_box.gd` y `planks_box.gd`, con los colores `paper` y `board` de la skin.
- Las paredes cercanas a la cámara son `wall_low`. Donde se juntan, acaban o cambian de alto va un poste (`Room.posts`): `wall_corner` o `wall_low_corner`.
- `variants`, en `skin.json`, son los modelos entre los que se alterna una pared, según su casilla. Las de los empleados son `wall_staff`.
- `world/scenery.gd` es el paisaje: la calle (`street`, un trozo que se repite) y lo que se reparte al azar, en `scenery`, de `skin.json`. Nunca tapa el local. Lo que va en un sitio fijo es un adorno (`decor`) con `outside`; `clear` es lo que se le deja libre alrededor.
- `village_texture` es la paleta propia del exterior y las paredes de madera. También va sin pérdida.
- `ui/shop_card.gd` son las tarjetas de Reformas. El dibujo de Terreno es `section_land`, en `models`.
- `dungeon_texture` y `restaurantbits_texture` se importan sin pérdida: con compresión de vídeo, los grises salen verdosos.
- Al colocar un mueble, `WorldView.show_front` pinta una flecha hacia su frente (`Building.front`): el frente de un modelo es su +z.
- En `models`, una pieza con `levels` solo sale en esos niveles del puesto: así cambia al mejorarlo, también en `station_2_empty`. `WorldView.redraw_item` lo vuelve a dibujar.
  `ui/upgrade_paper.gd` es el papel de mejorar: la foto de ahora, la de después y lo que se gana.
  Una mesa también tiene `levels`, con `decor`, y en ellos `level` es el nivel del local que pide: `GameState.can_upgrade`. Su `level` llega también al modelo del asiento, `spot`.
- En `models`, `turn` gira una pieza en el suelo y `tilt` la tumba.
- `core/building.gd` es lo que ha construido el jugador (zonas y muebles). `core/room.gd` calcula por dónde se anda y se rehace si cambia.
- En una zona, `walls` son los lados que llevan pared (`walled` es por todos) y `needs`, otra zona que hay que tener antes.
- Un local puede traer lo suyo: `spots` (huecos y cola de un puesto), `places` (dónde cae lo comprado) y, en la skin, `floor_staff_2`, `wall_2`... y adornos con `site`.
- `GameState.manager` son las habilidades del jugador: un `Employee` que no está en `employees`. En la jornada, `Day.manager`.
- Los locales van en `sites`, en `rules.json`: el nivel dice en cuál se está. Usar `building.site`, nunca `rules.sites[0]`. Las zonas con el mismo papel llevan el mismo id en todos. Lo que vale un producto, `building.base_price`.
- `GameState.move` es la mudanza. `tests/try_move.tscn` es el juego empezando con la carta, con su propio archivo de partida. Con `-- 15` o `-- 20` empieza en ese nivel, con el local montado.
- Lo nuevo de cada nivel va en `unlock`, en `levels`, y se explica con los textos `unlock_<id>_title` y `unlock_<id>` de la skin.
- Puede haber varios puestos iguales: usar `Day.station_for`, no `Building.station_of`, para saber a cuál ir.
- `core/pantry.gd` es la despensa: las unidades de `supplies` que llenan los puestos. Mientras es gratis, `GameState.day_pantry()` da una que no se acaba (`is_free`) y `active_pantry()`, null. Para saber si algo se puede preparar, `Day.can_make`, no `station_of`; y si puede una persona concreta, `Day.can_use`. Lo que trae de ella va en `Worker.supply`.
- En `models`, una pieza con `supply` es lo que queda en la despensa: se ve con `from` unidades o más, y antes de `until`.
- `core/guest.gd` son los clientes especiales: lo que hacen lo dice `task`, en `guests`. Los textos de sus avisos son `<id>_info` y `<id>_<resultado>`; su aspecto, en `characters.guests` de la skin, y lo que llevan en las manos, en `models`.
- `core/stock.gd` son las raciones que quedan en un puesto, si tiene `batch` en las reglas. La skin puede traer su modelo vacío: `station_2_empty`.
- En un producto, `level` es desde cuándo lo piden los clientes: el mismo nivel en que se puede conseguir su puesto. Si no lo hay, se van.
- Los encargos van en `requests`, en `rules.json`. `Day.request` es el de hoy y `Day.crate`, su caja: no es un mueble del local ni ocupa sitio.
- Un encargo con `goods` pide varias cosas. El que lleva `final` es el del último nivel: `GameState.is_final_ready` y `is_complete`.
  Usar `GameRules.goods_of` y `state.offered_request`, nunca `product` y `count` a pelo.
- `stains_limit`, en un local de `sites`: con cuántas manchas está todo sucio. En una despensa, `storage` 0 es solo sitio para ver cosas.
- En una zona de `rules.json`, `level` es el nivel que pide, `items` lo que trae y `walled` la separa de la sala. En un puesto, `area` es la única zona donde cabe.
- Un mueble con `improves` (un trabajo) e `improve` (puntos) sube la calidad de lo que sirve ese trabajo. Cada nivel dice en `improve` cuántos espera.
- Un mueble con `flat` es una alfombra: se pisa, va debajo de otros y solo choca con otra alfombra (`Building.is_flat`).
- `ui/credits_panel.gd` son los créditos y las licencias: se leen de `credits` y `licenses`, de `skin.json`. Un autor nuevo se apunta ahí y en `CREDITS.md`.
- `part_of` en una zona: es la ampliación de otra y pide tenerla. Las casillas negativas son terreno añadido a la izquierda y arriba (`plot_from`): así no se mueven las partidas guardadas.
- Bebidas en la barra (`counter`) y comidas en la mesa (`table`). Cada trabajo sirve todos los productos de su lista `products`: uno nuevo se añade ahí. Su dibujo, en `models` de la skin (`job_2`).
- En un puesto, `place` es dónde cae lo comprado, `[x, y, giro]`. Si un puesto cambia de `size`, `Building._make_room` recoloca los de las partidas guardadas.
- En `rules.json`, `staff` marca la zona de empleados y lo que solo va en ella; `fixed`, lo que no se mueve.
- Posiciones del motor: [x, y] desde arriba. La cámara está girada 45° e inclinada 35°: la x va hacia abajo a la derecha y la y, hacia abajo a la izquierda.
- El nombre del juego es `name`, en la skin y en cada `lang/`. El de la app, `package/name` en la exportación y `config/name_localized` en `project.godot`.
  `config/name` no se toca: de él sale la carpeta de las partidas.
- La skin activa está en `game/skin`, en `project.godot`. Para exportar otro juego: `skin.spa="spa"` en esa sección y la
  etiqueta `spa` en su exportación. Los JSON no se exportan solos: ponerlos en `include_filter`.
- El juego abre en `ui/studio_screen.tscn`, el nombre del estudio: igual en todos los juegos, así que su texto va en la escena. Un toque la salta.
- El icono está en `skins/tavern/icon/`. La APK de prueba: `<godot> --headless --path . --export-debug Android build/taberna.apk`.
- Todo asset ajeno se apunta con su autor, enlace y licencia al añadirlo.
- Código en inglés, con tipos. Comentarios en español.
- Pensar en móviles lentos: renderizador Compatibility, horizontal, botones grandes.

## Comprobar

Godot está en `C:/Users/Usuario/Desktop/Godot_v4.7-stable_win64.exe`.

```
<godot> --headless --path . --import
<godot> --headless --path . --quit-after 5
<godot> --headless --path . -s res://tests/test_core.gd
```

Con `-- 0 4` al final, las pruebas hacen solo la primera de cuatro partes: lanzar las cuatro (0 a 3) a la vez.

`tests/capture.tscn` es el juego de verdad jugado por `tests/bot.gd`: sirve para verlo y para capturas.
Con `-- big` enseña el local ampliado. Tras tocar `ui/main.tscn`, rehacerla igual, con `tests/auto_play.gd` como script.

`tests/skins/other` es una skin incompleta a propósito: comprueba que las reglas valen para otro juego.

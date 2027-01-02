# Créditos

Todos los modelos, texturas y animaciones de `models/` son de Kay Lousberg (www.kaylousberg.com).
Licencia CC0 1.0: uso comercial permitido, sin obligación de citar.

- [KayKit Dungeon Pack 1.1, Free](https://kaylousberg.itch.io/kaykit-dungeon-remastered): local, paredes con ventana, muebles, cofres, barriles, botellas, cajas de vino y piedras del horno.
- [KayKit Restaurant Bits 1.0, Free](https://kaylousberg.itch.io/restaurant-bits): ollas, cuencos, filete, patata, bollo, estofado, plato de carne, la caja de los encargos, las de verduras y carne, tarros, tabla, cuchillo, jamón, pan, plato, harina y los colores del suelo de la segunda cocina.
- [KayKit Adventurers 2.0, Free](https://kaylousberg.itch.io/kaykit-adventurers): personajes, jarras, libro y espada.
- [KayKit Character Animations 1.1](https://kaylousberg.itch.io/kaykit-character-animations): animaciones.

## Sonido

Todo lo de `sounds/` es CC0 1.0. Los efectos están recortados e igualados de volumen.

- Música, de RandomMind: [The Old Tower Inn](https://opengameart.org/content/medieval-the-old-tower-inn) (`music_menu`), [Minstrel Dance](https://opengameart.org/content/medieval-minstrel-dance) (`music_day_1`), [King's Feast](https://opengameart.org/content/medieval-kings-feast) (`music_day_2`), [The Bard's Tale](https://opengameart.org/content/medieval-the-bards-tale) (`music_board`) y [Victory Theme](https://opengameart.org/content/medieval-victory-theme) (`music_final` y su comienzo, `music_level_up`).
- [50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects), de Kenney (www.kenney.nl): `paper`, `door`, `coin_1`, `coins_1` y `step`.
- [Interface Sounds](https://opengameart.org/content/interface-sounds), de Kenney: `no`.
- [85 Short music jingles](https://opengameart.org/content/85-short-music-jingles), de Kenney: `day_end` (melodía propia con una de sus notas), `good`, `bad` y `guest`.
- [Fantasy Accessory SFX Library](https://opengameart.org/node/48440), de Vehicle: `button`, `mug`, `bowl`, `place`, `coin_2`, `coin_3` y `coins_2`.
- [Teapot sounds](https://opengameart.org/node/157988), de liltechdude: `pour`.
- [Boiling water loops](https://opengameart.org/content/boiling-water-loops), de TinyWorlds: `cook` y `oven`.
- BigSoundBank, de Joseph Sardin: [escoba](https://bigsoundbank.com/broom-s0024.html) (`broom`), suspiros [1404](https://bigsoundbank.com/sigh-by-the-nose-s1404.html) y [1405](https://bigsoundbank.com/sound-1405-sigh-by-the-mouth.html) (`sigh` y, con un golpe de `place`, `lost`: `tools/sounds/lost.py`) y [restaurante](https://bigsoundbank.com/small-restaurant-conversations-s3542.html) (`crowd`).

## Letras

Con licencia [SIL Open Font License 1.1](https://openfontlicense.org): se pueden usar en un juego, también de pago, con su licencia al lado (`fonts/OFL-*.txt`).

- `TabernaTitle` sale de [Almendra Bold](https://fonts.google.com/specimen/Almendra), de Ana Sanfelippo. Lleva otro nombre porque le faltan los números (`tools/fonts/title_font.py`).
- [Grenze Gotisch](https://fonts.google.com/specimen/Grenze+Gotisch), de Omnibus-Type: los números de los títulos.

## Modelos propios

`floor_diamonds` es propio: un suelo de rombos con la textura de KayKit Restaurant Bits.
También lo son, con los colores de la textura de KayKit Dungeon Pack: `hearth` (el hogar de los calderos), `stove_logs`, `stove_stone` y `stove_rail` (sus encimeras y el colgador), `keg_stand` y `skep` (el soporte y la colmena de la hidromiel), `wine_rack`, `wine_bottles` y `grapes` (el botellero y las uvas), `stove_spices`, `stove_spices_meat`, `drink_shelf`, `spice_shelf`, `wine_bottles_few`, `goblets`, `keg_tap`, `hops`, `bread_peel` y `bread_basket` (lo que ganan los puestos al mejorarlos), `table_cloth`, `table_candle`, `table_flowers` y `cushion` (la mesa mejorada), `fire` (la leña y las llamas), `bar` (la barra), `wall_low` y `wall_low_corner` (el muro bajo) y `rack_long`, `rack_medium` y `rack_small` (las estanterías de la despensa).
Y los adornos: `sink` (el fregadero), `herb_rack` (las hierbas), `dresser` (la alacena), `block` (el tajo), `mug_shelf` (el jarrero), `tub` (la tina), `fireplace`, `rug_long`, `rug_round`, `target` (la diana), `lute`, `bookcase` y `pot_plant`.
Con colores propios (`village_texture`): las paredes de madera (`wall_timber*`), el poste de piedra (`wall_stone_corner`), los postes de la entrada y del tablón (`door_post`, `board_post`), la ventana pequeña (`window_small`; su pared, `wall_window`, es el `wall` de KayKit con un hueco), las calles (`street_*`) y todo el paisaje: árboles, arbustos, hierba, flores, rocas, casas, pozo, huerto, valla, carro, leña, farola, cartel y jardineras.
Con piezas de los personajes de KayKit Adventurers y colores propios (`people_texture`): `innkeeper` y `boss` (el dueño en la primera taberna y en la segunda), `crier` (el pregonero), `waiter_1` a `waiter_3`, `waitress_1` a `waitress_3`, `king` y `queen` (los reyes) y `noble_1` y `noble_2` (los nobles).
`mage_happy` es la maga de KayKit con las cejas levantadas y una sonrisa: la de la portada.
`tray`, `spoon` y `fork` son propios. `moves` son las animaciones propias de llevar cosas, sentarse a la mesa, beber y comer, para el mismo esqueleto.
También son propios el dibujo de Terreno (`land`), la campana del pregonero (`bell`), el de la taberna grande (`inn`), el trono (`throne`, `throne_table`), la mesa del rey (`royal_table`), el portón (`gate`, `gate_leaf`), la telaraña (`cobweb`), el polvo (`dust_*`) , la luz de la puerta (`daylight`), la carretilla (`handcart`), el prado (`meadow`) y el solar (`lot`), la alfombra roja (`carpet`) y el banquete (`feast`, `feast_goblet`, `feast_candles`).

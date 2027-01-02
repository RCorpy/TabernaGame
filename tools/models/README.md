# Modelos propios

Los programas que hacen los modelos propios de la taberna. El juego no los usa: `.gdignore` los aparta de Godot y de la APK.

Hace falta Python con `numpy` y `pillow`. Se lanzan desde la carpeta del proyecto y escriben en `skins/tavern/models`:

| Programa | Qué hace |
|---|---|
| `python tools/models/people.py` | El dueño de cada taberna, el pregonero y su campana, los camareros, los reyes y los nobles, el trono, el banquete, la bandeja, los cubiertos, su paleta (`people_texture`) y las animaciones (`moves`) |
| `python tools/models/village.py` | El paisaje, el dibujo de la taberna grande, las calles, las paredes de madera, la ventana pequeña y su paleta (`village_texture`) |
| `python tools/models/models.py` | El hogar y el fuego de los calderos, el muro bajo, la barra, las estanterías, las encimeras (`stove_*`), la hidromiel y el vino (`keg_stand`, `skep`, `wine_*`, `grapes`) y el dibujo de Terreno |
| `python tools/models/wallhole.py` | `wall_window`: la pared de KayKit con un hueco para la ventana |
| `python tools/models/clip.py` | No escribe nada: dice si lo que lleva un personaje en la mano se le mete en la cabeza o en el cuerpo |

- `moves.py` y `wallread.py` los usan los demás.
- `Rogue.glb` es un personaje de KayKit Adventurers 2.0 (CC0). Solo se usa aquí, para sacar piezas.
- Al cambiar una paleta, comprobar que Godot la sigue importando sin pérdida.
- `floor_diamonds` se hizo a mano y no tiene programa.

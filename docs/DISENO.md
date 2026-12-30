# Diseño

Investigación del 30-12-2026. **Nada de esto está decidido todavía**: son propuestas.

## Decidido

- Godot 4.7, móvil, vertical, ligero. Primera skin: taberna.
- Las mecánicas no dependen de la skin.

## Por decidir

### 1. Tipo de juego

| Opción | A favor | En contra |
|---|---|---|
| A. Personaje | Más vivo, tareas claras | Más trabajo: movimiento, choques, animaciones |
| B. Solo gestión | Más simple, cercano a incremental-base | Menos que hacer con las manos |
| **C. Híbrido (propuesta)** | Empiezas sirviendo tú y contratas para automatizar | Hay que equilibrar las dos partes |

En C, el jugador y los empleados hacen las mismas tareas: coger, preparar, llevar, cobrar, limpiar.
Un empleado es quien las hace solo. Así, pasar a B sería quitar al personaje, sin rehacer el motor.

### 2. Cámara y gráficos

| Opción | A favor | En contra |
|---|---|---|
| **3D low poly, cámara fija en diagonal (propuesta)** | Las animaciones se comparten entre skins; se gira y amplía sin redibujar | Hay que vigilar el rendimiento en móviles lentos |
| 2D pixel art, desde arriba | Lo más ligero | Cada personaje necesita sus dibujos por dirección |
| 2D isométrico | Muy vistoso | Los packs vistos no traen personajes animados o no lo dicen |

### 3. Assets

Precios vistos el 30-12-2026 en itch.io. En KayKit, el texto y el botón de compra dan mínimos distintos.

| Pack | Precio | Licencia | Sirve para |
|---|---|---|---|
| [KayKit Restaurant Bits](https://kaylousberg.itch.io/restaurant-bits) | Gratis, 140+ modelos | CC0 | Cocina y comida |
| [KayKit Dungeon](https://kaylousberg.itch.io/kaykit-dungeon-remastered) | Gratis, 200; Extra 4-8 $ | CC0 | Local medieval. La barra y las piezas de taberna, solo en Extra |
| [KayKit Adventurers](https://kaylousberg.itch.io/kaykit-adventurers) | Gratis, 5 personajes | CC0 | Clientes y empleados de fantasía; gremio |
| [KayKit Animations](https://kaylousberg.itch.io/kaykit-character-animations) | Gratis, 150+ | CC0 | Andar, sentarse, trabajar. No nombra «llevar cosas» |
| [KayKit Furniture Bits](https://kaylousberg.itch.io/furniture-bits) | Gratis, 50+ | CC0 | Muebles para cualquier skin |
| [Kenney Mini Market](https://kenney.nl/assets/mini-market) | Página sin comprobar | CC0 según el buscador | Supermercado |
| [LimeZu Modern Interiors](https://limezu.itch.io/moderninteriors) | Desde 1,50 $ | Comercial, con créditos | Alternativa 2D; supermercado |

Sin resolver: ningún pack visto cubre el spa, y falta gente moderna para supermercado y spa.

### 4. Mecánicas

Orden propuesto. Cada paso se puede jugar antes de empezar el siguiente.

1. **Bucle mínimo:** llega un cliente, se sienta, pide, se le sirve, paga y se va.
2. **Mejoras:** velocidad, cantidad que se lleva, precio.
3. **Empleados:** cada uno cubre una tarea y tiene niveles.
4. **Ampliar:** comprar mesas, puestos y salas en huecos ya preparados. Construcción libre, no: es incómoda en móvil.
5. **Cuellos de botella:** limpieza, paciencia, horas punta.
6. **Ganancias sin jugar**, con un límite de horas.
7. **Local nuevo**, que hace de reinicio con mejora permanente.

Para más adelante: clientes especiales, encargos, decoración, ingredientes.

### Referencias

- [My Perfect Hotel](https://blog.udonis.co/mobile-marketing/mobile-games/my-perfect-hotel): se puede jugar activo o dejar que trabaje el equipo.
- [Idle Restaurant Tycoon](https://kolibrigames.com/blog/lets-build-a-restaurant/): sin personaje. El interés está en los cuellos de botella.
- [Idle Inn Empire](https://apps.apple.com/app/id1518975917): taberna medieval sin personaje. Una reseña se queja de lo lento que avanza.
- [Towny Bar](https://siurellgames.itch.io/towny-bar): lanzar bebidas con el dedo, en jornadas de pocos minutos.
- [GameAnalytics](https://www.gameanalytics.com/blog/how-to-make-an-idle-game-adjust): sesiones medias de 8 min en juegos idle; aconseja no depender de una sola mecánica.

No hay datos que comparen con y sin personaje. Se decide mejor con un prototipo.

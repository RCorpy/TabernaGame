# Diseño

Investigación del 30-12-2026. Lo que no está en «Decidido» son propuestas.

## Decidido

- Godot 4.7, móvil, horizontal, ligero. Primera skin: taberna.
- Las mecánicas no dependen de la skin.
- No es un juego incremental: sin reinicios. Un local nuevo sería contenido, no volver a empezar.
- Assets: probar primero lo gratuito de KayKit. Comprar solo cuando falte algo concreto.
- Juego activo, por jornadas: sin jugar no pasa nada. Sin esperas de tiempo real.
- Entre jornadas: construir, comprar existencias y subir de nivel a los trabajadores que tengan experiencia.
- Cámara isométrica: girada 45° e inclinada 35°. Se mueve deslizando el dedo y se acerca pellizcando.
- Control: un toque manda al encargado allí. Tocar un puesto prepara; tocar a un cliente, le sirve.
  Sin cola de órdenes: un toque nuevo sustituye al anterior.
  Se lleva una sola cosa, y mientras se prepara se ve dentro del círculo. El cliente paga solo, al terminar.
  De camino también sirve a quien le pille al lado. Preparar y tirar, solo si se toca.
- Empiezas con un local modesto en una parcela y la vas llenando. Con sitio para empleados: que no parezca lleno.
- **El jugador es el arquitecto:** entre jornadas coloca y gira mesas, puestos y papelera. La distribución importa,
  porque decide cuánto se anda. Los asientos van con su mesa y nadie los pisa.
- 3D low poly con personaje. Es el encargado: hace el trabajo de los empleados para acelerar la taberna.
- Mecánicas aceptadas: servir clientes, mejoras, empleados, ampliar, limpieza, paciencia y horas punta.

## Día y noche

| De día (la jornada) | De noche (entre jornadas) |
|---|---|
| Preparar y servir | Ampliar: mesas, puestos, salas |
| Decidir a qué empleado ayudar | Contratar y subir de nivel |
| Atender horas punta | Comprar existencias |

Los empleados ganan experiencia por cada tarea hecha de día. De noche se gasta en subir de nivel.

Propuestas, sin decidir:

- **Algo que solo haga el encargado:** animar a un empleado al pasar a su lado, o calmar a un cliente impaciente.
  Si solo hace lo mismo que ellos, deja de importar cuando hay muchos.
- **Pista para mañana:** saber de noche qué se pedirá más, para que comprar existencias sea una decisión.

## La parcela

- Se compran zonas enteras (`areas`, en `rules.json`), nunca casillas sueltas, y solo si tocan lo que ya se tiene.
- La parcela mide 5×5 casillas de 4 metros. Se empieza con la sala de 3×3 y, a su izquierda, la zona de empleados.
  Se pueden comprar otras cuatro: derecha, fondo y dos esquinas.
- Las paredes salen solas en los bordes. Son bajas las del lado de la cámara y las que taparían otra sala.
- La calle va por delante. La puerta da a ella y no se mueve.
- Al reformar no se admite nada que se solape, se salga o deje algún sitio sin acceso desde la puerta.

## Zona de empleados y barra

- La zona de la izquierda viene incluida y es solo para trabajar: cocina, barril y papelera no salen de ella,
  y las mesas no entran. La barra y el barril son fijos; la cocina y la papelera se pueden mover.
- La cerveza se pide de pie en la barra, el cliente la coge y se la lleva a su asiento. La comida se sirve en la mesa.
- Se sirve por encima de la barra, sin dar la vuelta. El barril se usa desde dentro.
- Se pide a un lado del barril, de dos en dos. Si está ocupado, se hace cola (tres sitios) y la espera cuenta.
  Con la cola llena, quien llega se da la vuelta en la puerta: no baja la fama, pero se pierde la venta.
- El hueco de pedir y el de la cola están reservados: ahí no se colocan muebles.
- En `rules.json` cada producto dice cómo se entrega: `"delivery": "counter"` o `"table"`.
- Más adelante, un empleado podrá dedicarse a la barra.

## Satisfacción, reputación y propina

- Cada cliente se va con una satisfacción: la media de sus notas, según los pesos de `opinion`, en `rules.json`.
  - **Rapidez** (4): perfecta hasta 5 segundos y baja hasta 0 cuando está a punto de irse.
  - **Calidad** (3): el nivel del barril o de la cocina. Mejorarlos también los hace más rápidos.
  - **Ambiente** (3): decoración y suelo juntos. Sin decorar es un 40 %; cada adorno lo sube y las manchas quitan
    hasta el 70 % de lo que haya. Se puede repetir adorno: suma igual. Los caros decoran más.
- Los adornos se compran y se colocan al reformar. Ocupan suelo, así que compiten con las mesas.
- Los clientes dejan manchas por donde pasan, como mucho seis. Cada día empieza limpio. El jugador no limpia: hace
  falta un empleado. Las mesas se recogen solas.
- **Nota del día:** la media de todos los clientes. Los que se van sin nada cuentan como 0.
- **Reputación** («fama», de 0 a 100): cada cliente la acerca un poco a su satisfacción. Quien se va sin nada cuenta como 0.
  Decide cada cuánto llega gente. Las mesas no atraen clientes, pero dan sitio.
- **Propina:** solo desde un 60 % de satisfacción, y crece hasta el 60 % del precio.
- El resumen del día enseña cada nota, para saber qué mejorar.

## Niveles del local

- No bajan nunca. Se sube tras 3 días seguidos con la nota del día que pide el nivel: 55, 65, 75 y 85.
  Un día por debajo pone la cuenta a cero. La lista está en `levels`, en `rules.json`: se alarga añadiendo líneas.
- Cada nivel trae más clientes (hasta un 50 % más) y más manchas (hasta dos veces y media).
- El nivel también dice cuántos empleados caben: 1, 2, 2, 3 y 4.

## Empleados

- Cada día se ofrecen tres, cada uno con su nombre y sus habilidades. Se contratan y se despiden entre jornadas.
- **Trabajos:** limpieza, barra (prepara y sirve la cerveza) y cocina (prepara y lleva la comida). Cualquiera puede hacer
  cualquiera. Se cambia cuando se quiera, también en mitad de la jornada: deja lo que tenía entre manos.
- **Habilidades:** una por trabajo, de 1 a 10. Solo cambian lo rápido que se hace. Con 5 va como el jugador.
- **Experiencia:** 1 por tarea, en el trabajo que se hace. Con la suficiente, se paga para subir esa habilidad.
- **Sueldo:** 2 de oro al día por cada punto de habilidad, sumándolas todas. Si no llega el oro, no se queda a deber.
- Los números están en `jobs` y `staff`, en `rules.json`. Lo que hace cada trabajo, en `core/job.gd`.

## Construcción con imágenes

Cada cosa en venta enseña su modelo y su precio, sin nombre. Las fotos salen solas de los modelos de la skin
(`ui/thumbnail.gd`). Los iconos de `ui/icons` son propios y valen para cualquier skin.

## Hacia dónde crece (idea del usuario, sin programar)

- Empezar con muy poco: barra pequeña y solo cerveza. La comida llega después.
- El local se amplía hacia la derecha y hacia abajo. Arriba queda la cocina.
- Un menú de mejoras para lo de arriba: ampliar la barra y la cocina, o añadir un cuarto de empleados.
- En el cuarto de empleados se cambian los trabajos, y quizá cada uno va a ponerse el atuendo del suyo.

## Ideas aceptadas, sin definir (no programar aún)

- **Más niveles:** cinco son pocos para un juego completo. Harán falta también más mejoras y adornos.
- **Cocinar:** una mecánica propia para la comida, no solo esperar y servirla.

## Ritmo

Con el bot, que es más rápido que una persona, comprando mejoras y decoración, en tres partidas simuladas de 16 días:

| Empleados | Oro por jornada, antes de sueldos | Sueldos | Nivel |
|---|---|---|---|
| Ninguno | 218 a 251 | 0 | 4 |
| Primero limpieza | 282 a 293 | 78 a 96 | 5 |
| Primero barra | 316 a 324 | 66 a 74 | 4 o 5 |

## Hecho

Jornada con dos productos, control con toques, zoom, paciencia y resumen. Reforma entre jornadas, compra de zonas y de mesas.
La partida se guarda al acabar la jornada, al comprar y al salir de la reforma, en `user://saves/<skin>.json`.

## Investigación y opciones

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

Precios vistos el 30-12-2026 en itch.io. KayKit y Tiny Treats están al 50 %: se da el precio rebajado y el normal.

| Pack | Precio | Licencia | Sirve para |
|---|---|---|---|
| [KayKit Restaurant Bits](https://kaylousberg.itch.io/restaurant-bits) | Gratis, 140+ modelos | CC0 | Cocina y comida |
| [KayKit Dungeon](https://kaylousberg.itch.io/kaykit-dungeon-remastered) | Gratis, 200; Extra 3,97 $ (normal 7,95 $) | CC0 | Local medieval |
| [KayKit Adventurers](https://kaylousberg.itch.io/kaykit-adventurers) | Gratis, 5 personajes | CC0 | Clientes y empleados de fantasía; gremio |
| [KayKit Animations](https://kaylousberg.itch.io/kaykit-character-animations) | Gratis, 150+ | CC0 | Andar, sentarse, trabajar. No nombra «llevar cosas» |
| [KayKit Furniture Bits](https://kaylousberg.itch.io/furniture-bits) | Gratis, 50+ | CC0 | Muebles para cualquier skin |
| [Kenney Mini Market](https://kenney.nl/assets/mini-market) | Página sin comprobar | CC0 según el buscador | Supermercado |
| [LimeZu Modern Interiors](https://limezu.itch.io/moderninteriors) | Desde 1,50 $ | Comercial, con créditos | Alternativa 2D; supermercado |
| [Tiny Treats](https://tinytreats.itch.io/) | Según el set | Sin comprobar | Baño, plantas, panadería: base para el spa. Hecho a la escala de KayKit |

Dungeon, según las imágenes de su página:

- **Gratis:** suelos, paredes, puertas, escaleras, barriles, cajas, mesas, sillas, taburetes, estanterías, botellas, platos, velas, camas sencillas.
- **De pago (Extra):** barra modular, mesa redonda y taburetes de bar, literas y camas buenas, vigas, más paredes y 6 variantes de color.

El Extra de Restaurant Bits es pizzería y heladería: no hace falta para la taberna.
Sin resolver: falta gente moderna para supermercado y spa.

### 4. Mecánicas

Orden propuesto. Cada paso se puede jugar antes de empezar el siguiente.

1. **Bucle mínimo:** llega un cliente, se sienta, pide, se le sirve, paga y se va.
2. **Mejoras:** velocidad, cantidad que se lleva, precio.
3. **Empleados:** cada uno cubre una tarea y tiene niveles.
4. **Ampliar:** comprar mesas, puestos y salas en huecos ya preparados. Construcción libre, no: es incómoda en móvil.
5. **Cuellos de botella:** limpieza, paciencia, horas punta.

Para más adelante: otro local, clientes especiales, encargos, decoración, ingredientes.

### 5. Juego activo o con esperas

| | **Activo (propuesta)** | Con esperas |
|---|---|---|
| Qué pasa sin jugar | Nada | Se gana dinero y avanzan las obras |
| Mejoras y obras | Al momento | Tardan minutos u horas |
| A favor | Cada minuto cuenta; más fácil de equilibrar | Da un motivo para volver cada día |
| En contra | Servir tiene que ser divertido por sí mismo | El mejor momento es a menudo cerrar el juego |

Propuesta: activo, por **jornadas** de unos 3-5 min. Se abre, se atiende, se cierra, se ve el resumen y se gasta lo ganado.
Los empleados trabajan solo durante la jornada. La duración hay que probarla.
Añadir ganancias sin jugar a un juego activo es posible más tarde; quitar las esperas obligaría a equilibrarlo de nuevo.

### Referencias

- [My Perfect Hotel](https://blog.udonis.co/mobile-marketing/mobile-games/my-perfect-hotel): se puede jugar activo o dejar que trabaje el equipo.
- [Idle Restaurant Tycoon](https://kolibrigames.com/blog/lets-build-a-restaurant/): sin personaje. El interés está en los cuellos de botella.
- [Idle Inn Empire](https://apps.apple.com/app/id1518975917): taberna medieval sin personaje. Una reseña se queja de lo lento que avanza.
- [Towny Bar](https://siurellgames.itch.io/towny-bar): lanzar bebidas con el dedo, en jornadas de pocos minutos.
- [GameAnalytics](https://www.gameanalytics.com/blog/how-to-make-an-idle-game-adjust): sesiones medias de 8 min en juegos idle; aconseja no depender de una sola mecánica.

No hay datos que comparen con y sin personaje. Se decide mejor con un prototipo.

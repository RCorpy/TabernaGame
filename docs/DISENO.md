# Diseño

Investigación del 30-12-2026. Lo que no está en «Decidido» son propuestas.

## Decidido

- Se llama «Última Ronda», y «Last Round Tavern» en inglés.
- Godot 4.7, móvil, horizontal, ligero. Primera skin: taberna.
- Las mecánicas no dependen de la skin.
- No es un juego incremental: sin reinicios. Un local nuevo sería contenido, no volver a empezar.
- Assets: probar primero lo gratuito de KayKit. Comprar solo cuando falte algo concreto.
- Juego activo, por jornadas: sin jugar no pasa nada. Sin esperas de tiempo real.
- Entre jornadas: construir, comprar existencias y subir de nivel a los trabajadores que tengan experiencia.
- Cámara isométrica: girada 45° e inclinada 35°. Se mueve deslizando el dedo y se acerca pellizcando.
- Control: un toque manda al encargado allí. Tocar un puesto prepara; tocar a un cliente o su mesa, le sirve.
  Sin cola de órdenes: un toque nuevo sustituye al anterior.
  Se lleva una sola cosa, y mientras se prepara se ve dentro del círculo. El cliente paga solo, al terminar.
  Al ir a por un cliente solo le sirve a él. Sin nadie elegido, al pararse sirve a quien tenga al lado.
  Un toque en un puesto prepara una sola cosa. Coger otra distinta sustituye a la que se llevaba: no hay papelera.
  Si el puesto está vacío y ya se lleva algo, solo se llena, sin perder lo de las manos.
- Empiezas con un local modesto en una parcela y la vas llenando. Con sitio para empleados: que no parezca lleno.
- **El jugador es el arquitecto:** entre jornadas coloca y gira mesas y puestos. La distribución importa,
  porque decide cuánto se anda. Los asientos van con su mesa y nadie los pisa.
- 3D low poly con personaje. Es el encargado: hace el trabajo de los empleados para acelerar la taberna.
- El encargado va de azul y con bigote: nadie más viste así. En la primera taberna lleva gorra, mandil de cuero y un trapo al hombro; en la segunda, sombrero de pluma y botones dorados.
- La primera taberna es de piedra, en un camino de tierra, con huerto y leña. La segunda, de entramado de madera con ventanas y estandartes, en una calle empedrada con farolas.
- El jugador puede cambiar ese azul por otro color tocando su foto en Empleados, o desde el menú principal. También puede ir de verde. Granate y morado no se ofrecen, porque ya los lleva otra gente. Los empleados, de granate y delantal blanco. El bárbaro es un cliente.
- Empleados y clientes llevan las cosas en bandeja. En la mesa se les ve beber y comer.
- El primer día es corto: unos 5 clientes. Se empieza con 15 de oro, para poder pagar el caldero (30) al acabarlo, y basta con 33 de fama para el nivel 2.
- Una flecha enseña lo básico: el primer día, el barril y el cliente; el segundo, cómo comprar el caldero y, con él, guisar y servir en la mesa. Se va al servir la primera cerveza y el primer plato.
- El tablón enseña el nivel y una barra con la fama que falta para el siguiente. En el último, también los días seguidos.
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
- **Precio:** cada zona cuesta más que la anterior, sea cual sea: 120, 220 y 360 (`land_costs`). Las ampliaciones de la cocina y la despensa tienen su propio precio.
- La parcela mide 6×6 casillas de 4 metros. Se empieza con la sala de 3×3 y, a su izquierda, la zona de empleados y la despensa.
  Al fondo y a la izquierda crece la cocina; a la derecha y al fondo, la sala. Las casillas añadidas a la izquierda y arriba
  tienen números negativos, para no mover las partidas guardadas (`plot_from`).
  Se pueden comprar otras tres: derecha, fondo y una esquina. La otra esquina es la cocina: se tiene desde el principio, y se puede ampliar dos veces.
- Las paredes salen solas en los bordes. Son bajas las del lado de la cámara y las que taparían otra sala.
- La calle va por delante. La puerta da a ella y no se mueve.
- Al reformar no se admite nada que se solape, se salga o deje algún sitio sin acceso desde la puerta. Lo que no cabe se
  queda en rojo donde se suelte, para moverlo o girarlo. Al tocar otra cosa vuelve a su último sitio bueno.

## Zona de empleados y barra

- La zona de la izquierda viene incluida y es solo para trabajar: el barril no sale de ella y las mesas no entran.
  La barra y el barril son fijos.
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
  - **Calidad** (3): el nivel del barril o del caldero (40, 60 y 80 %) más 2,5 por cada punto de habilidad de quien
    prepara. El jugador no suma, así que el máximo solo se alcanza con buenos empleados.
  - **Ambiente** (3): decoración y suelo juntos. El 100 % de decoración es lo que se espera en cada nivel (`decor`, en
    `levels`): 4, 5, 8, 11, 15, 20, 22, 25, 28 y 31 puntos. Al subir de nivel, lo mismo vale menos. Sin decorar es un 40 %; cada adorno lo sube y las manchas quitan
    hasta el 70 % de lo que haya. Se puede repetir adorno: suma igual. Los caros decoran más.
- Los adornos se compran y se colocan al reformar. Ocupan suelo, así que compiten con las mesas.
- Tiesto, diana, laúd, librería y chimenea van apareciendo del nivel 2 al 6. Cada punto cuesta más o menos lo mismo que en los demás.
- **Mesas mejoradas:** desde el nivel 4, cada mesa se puede mejorar una vez, por 70: mantel, vela, flores y cojines. Suma 1,2 de decoración
  sin ocupar suelo. Solo eso: ni más asientos ni más precio. A cambio, desde el nivel 5 se espera algo más de decoración, para que los adornos sigan
  haciendo falta. Sin sillas con respaldo: taparían a los clientes.
- Las alfombras no estorban: se pisan y pueden ir bajo las mesas. Por eso solo hay tres de cada una. No caben en la cocina.
- Los clientes dejan manchas por donde pasan, como mucho seis. Cada día empieza limpio. El jugador no limpia: hace
  falta un empleado. Las mesas se recogen solas.
- **Nota del día:** la media de todos los clientes. Los que se van sin nada, o por no haber mesa, cuentan como 0.
- **Reputación** («fama», de 0 a 100): cada cliente la acerca un poco a su satisfacción. Quien se va sin nada cuenta como 0.
  Decide cada cuánto llega gente. Las mesas no atraen clientes, pero dan sitio.
- **Precio según la calidad:** lo bien hecho se cobra más, hasta un 40 % (`quality_price`). Cuentan el puesto, la habilidad de quien
  lo prepara y los adornos de cocina. La calidad puede pasar de 100 %: en la fama ya no suma, pero en el precio sí, hasta el 130 %.
  Un estofado va de 12 a 17, una hidromiel de 10 a 14 y una cerveza de 5 a 7.
- **Propina:** solo desde un 60 % de satisfacción, y crece hasta el 60 % del precio.
- El resumen del día enseña cada nota, para saber qué mejorar.

## Niveles del local

- No bajan nunca. Los primeros son para aprender y se suben rápido, al llegar a cierta fama: 36, 42, 60, 70, 74, 77, 78, 78 y 79.
- Basta con acabar un día con esa fama. En niveles más altos se podrá pedir mantenerla varios días seguidos, con `days`:
  está programado, pero ningún nivel lo usa.
  Si la nota no llega, la hoja del día dice qué es lo que más falla.
- La lista está en `levels`, en `rules.json`, y se alarga añadiendo líneas. `next_reputation` pide fama y `days`, si lo hay, cuántos días seguidos.
- Cada nivel trae más clientes (8, 11, 16, 30, 42, 50, 57, 65, 68 y 72 con fama media), más seguidos, y más manchas.
- El nivel también dice cuántos empleados caben: 0, 0, 2, 3, 4, 4, 4, 6, 6 y 6.
- **Cada nivel enseña una cosa nueva,** y un papiro la explica al llegar (`unlock`, en `levels`):

| Nivel | Novedad |
|---|---|
| 1 | Servir cerveza y cambiar el barril |
| 2 | Comida: se puede comprar el caldero |
| 3 | Empleados |
| 4 | Pregonero |
| 5 | Encargos |
| 6 | Hidromiel |
| 7 | Despensa: los barriles y los ingredientes se compran |
| 8 | Hasta seis empleados, y mucha más gente |
| 9 | Clientes especiales |
| 10 | Guiso de carne, con su caldero |

  Más arriba ya no hace falta algo nuevo en cada uno.

## Jornada

- Dura lo que se tarde en atender a los clientes del día. Cuántos vienen depende del nivel y de la fama, hasta un 30 % más o menos.
- Cuántos se esperan es un dato oculto, para no llenar la pantalla. Solo se enseña en el tablón, junto a la publicidad.
- El sol avanza según van llegando. Ver «Menú inicial y marcadores».
- **Pausa:** un botón arriba a la derecha para el juego. Dentro se sigue, se cierra la puerta, se cambia el idioma o se sale al menú. También se abre
  sola al volver de otra app, y con el botón «atrás» de Android, que antes cerraba el juego en mitad del día.
- **Velocidad:** un botón junto a la pausa: ×1, ×1.5 y ×2. Acelera todo por igual, así que no cambia lo que se gana ni la fama, pero deja
  menos tiempo para pensar. Se recuerda para las siguientes jornadas.
- **Cerrar antes:** desde la pausa. No entra nadie más y se atiende a los de dentro. Ese día no se sube de nivel ni cuenta para el
  Banquete real, aunque si falta fama la cuenta se pierde igual. No se puede acabar al instante: castigaba por gente que ya estaba dentro.
- **Toques:** si el dedo no acierta en nada, vale lo que haya cerca, con un mínimo en la pantalla para cuando se ve de lejos.
  Entre dos cosas juntas gana la que sirve de algo: con una cerveza en la mano, el cliente que la pide.
- **Mesas:** si no queda ningún asiento, el siguiente espera un poco, se asoma y se va enfadado, con una mesa sobre la cabeza.
  Baja la fama y la nota, y la hoja del día lo dice. Lo que espera depende del nivel (`seat_wait`): de 10 segundos en el 1 a
  uno o menos desde el 4. Así al empezar bastan dos mesas y después no. En el nivel 4, simulado: con 8 asientos se ganan
  unos 280 al día y con 4, unos 215. En comer o beber tardan 8 segundos (`consume_seconds`). Reformas y el pregonero dicen cuántos asientos hay.
- Quien no cabe en la cola de la barra también sale en «Sin sitio», pero no baja la fama.

## Empleados

- Cada día se ofrecen tres, cada uno con su nombre y sus habilidades. Se contratan y se despiden entre jornadas.
- **Trabajos:** limpiar, bebidas (todas) y comidas (todas). Un plato o una bebida nuevos entran en el suyo. Cualquiera puede hacer
  cualquiera. Se elige en el tablón, en Empleados, antes de abrir, y **es para todo el día**. Durante la jornada no se cambia: quien está
  parado ya ayuda a los demás.
- **Prohibiciones:** cada toque en una tarea la cambia: ayuda si está libre (clara), principal (dorada), prohibida (tachada) y otra vez ayuda.
  Siempre hay una principal: al prohibirla vuelve la de antes. Lo prohibido no se hace nunca, tampoco para el encargo.
  Si nadie puede hacer algo, la pantalla lo avisa. El jugador puede servir, pero no limpiar. No hay tarea de reponer: quien cocina o sirve se trae lo suyo.
- La pantalla de Empleados es una lista, una fila por persona. Si no caben, se desliza. Como mucho hay ocho.
- **Llegada:** entran por la puerta al abrir, uno tras otro. Parados, no se ponen uno encima de otro.
- **Con el jugador:** le dejan el cliente al que va. Si se queda parado con algo en la mano, a los 3 segundos no cuentan con él.
- **Ayudar:** cada uno atiende primero lo suyo y deja lleno su puesto. Si está parado, hace lo que haga falta de los demás
  trabajos, empezando por el que mejor se le dé. Va al ritmo de su habilidad en eso, y gana experiencia en eso.
  Termina lo que ha empezado antes de volver a lo suyo.
- **Habilidades:** una por trabajo y otra de velocidad (la bota), de 1 a 10. La velocidad es lo deprisa que anda, en
  cualquier trabajo, y se practica con todos. Con más, se trabaja más rápido y lo que se prepara tiene más calidad. El jugador empieza con 5.
- **El jugador:** es la primera fila de la tabla. Empieza con 5 en bebidas, comidas y velocidad, mejora igual que los demás, no cobra, no limpia
  y conserva lo aprendido en la mudanza (`manager`, en `core/game_state.gd`).
- **Calidad de un plato:** cuenta la habilidad de quien lo saca del puesto, no la de quien guisó. Es interno: el jugador no lo ve.
- **Experiencia:** 1 por tarea, en el trabajo que se hace. Con la suficiente, se paga para subir esa habilidad.
- **Sueldo:** 2,5 de oro al día por cada punto de habilidad, sumándolas todas. Si no llega el oro, no se queda a deber.
- Los números están en `jobs` y `staff`, en `rules.json`. Lo que hace cada trabajo, en `core/job.gd`.

## Menú inicial y marcadores

- **Menú inicial:** tras la pantalla del estudio. La portada es una escena 3D animada: el tabernero corre con una bandeja llena de
  jarras y los clientes le reclaman. Botones: Jugar (sigue la última partida), Partidas y Ajustes.
  Jugar es un cartel de posada que cuelga del título con dos cadenas y se balancea.
- **Estilo:** la pausa, Ajustes y Partidas son tablas de madera que caen colgadas de dos cadenas, con un dibujo en cada una. Los idiomas llevan su bandera.
  Todos los botones y los cuadros del oro, «¡Última ronda!» y Reformas son también de madera; los que venden, despiden o borran, de madera roja. Las hojas siguen siendo de papel.
- **Partidas:** tres huecos. Tocar uno es jugarlo. La X lo borra, y pide un segundo toque.
- **El principio:** al empezar una partida, en cinco escenas y medio minuto: el jugador entra solo en una taberna cerrada desde hace años; ve un barril,
  dos mesas y telarañas; arregla un taburete; se la imagina llena, y vuelve a la realidad para servir la primera jarra. Enlaza con la última frase del
  final. Un toque pasa de escena y «Saltar» la quita. Cada partida la enseña una vez.
- **Pantalla encendida:** solo mientras el local trabaja y mientras se cuentan el principio, la mudanza y el final. En el tablón, la tienda, la hoja del día y la pausa, el móvil descansa.
- **Volver al menú:** desde Ajustes, en el tablón, y desde la pausa. A mitad del día se pierde lo de hoy, y pide un segundo toque.
- **Durante la jornada:** el oro arriba a la izquierda; velocidad y pausa arriba a la derecha. Ni la fama, ni el día, ni el nivel: salen en la hoja del día.
- **El reloj,** abajo a la derecha, es un disco de madera que gira, con el sol en una mitad y la luna en la otra. Una flecha fija señala el momento:
  del amanecer al anochecer y, con la puerta cerrada, la luna.
  Abajo a la izquierda taparía la puerta.
- El botón «atrás» de Android da un paso atrás, hasta el menú. Solo ahí cierra el juego.

## Hoja del día y tablón

- Al acabar el día, una hoja con las cuentas y las notas se va escribiendo sola. Al tocarla sale entera. Se guarda.
- De ahí se va al tablón, que son tablas de madera con papeles viejos clavados. Al volver a una partida empezada se entra por él.
  Se sale con «Abrir taberna»; no hay ninguna pantalla intermedia. Cada papel es una cosa:
  - **Currículums:** los que se ofrecen hoy. Cada uno abre el suyo, para contratar.
  - **Reformas:** mover, girar, comprar y mejorar.
  - **La hoja del último día,** para volver a verla.
  - **Pregonero:** trae un 25 % o un 50 % más de clientes en la próxima jornada. Cuesta 3 de oro por cada cliente de más
    y se paga una vez al día. Llegan más seguidos: con empleados compensa; sin ellos, no se da abasto y baja la fama.
  - **Empleados:** repartir trabajos, mejorar y despedir.
  - **Ajustes:** un cartel arriba, con el idioma. El volumen irá ahí también. Sin elegir ninguno, se usa el del móvil.
  - **Encargos:** desde el nivel 5, a veces. Ver «Encargos».
- Los números del pregonero están en `publicity`, en `rules.json`.

## Encargos

- Desde el nivel 5 sale uno la mitad de las noches, y seguro al llegar a ese nivel. Solo piden lo que ya se puede preparar,
  por si acaso: al nivel 5 no se debería llegar sin caldero.
- Valen para la jornada que se va a abrir. Se aceptan o se ignoran; ignorarlos no cuesta nada, y aceptados no se pueden quitar.
- Hay una caja en la calle, junto a la puerta, con un marcador («7/20»). Está lejos del barril: llenarla cuesta paseos. Se toca llevando lo que piden y se deja una unidad.
- Los empleados parados también la llenan, después de atender, limpiar y rellenar.
- Al completarla se cobra y sube la fama. Si al cerrar falta algo, no se cobra nada y se pierden 8 de fama.

| Encargo | Piden | Oro | Fama |
|---|---|---|---|
| Boda | 20 cervezas | 185 | +6 |
| Banquete del gremio | 10 estofados | 230 | +6 |
| Cumpleaños | 10 cervezas | 90 | +3 |
| Fiesta de la cosecha | 12 hidromieles | 255 | +6 |

Los números, en `requests`, `requests_chance` y `requests_fail`, en `rules.json`. En la simulación se completan todos: la boda, casi
al cerrar con tres empleados y hacia el minuto 1 con cuatro. Al usuario le parece bien la dificultad.

- **Antes los clientes que la caja:** con alguien en la cola, un empleado no sale a llenarla; se queda con una ya lista en las manos.
  Y a quien va hacia el mostrador ya se le prepara lo suyo. Simulado: la espera por una bebida baja de 7 a menos de 4 segundos;
  la caja se llena algo más despacio en los niveles altos (del 89 al 67 % sin ayuda del jugador, en el nivel 9).

## Cocina

- Se empieza solo con cerveza.
- **Variedad:** nadie pide algo antes de poder desbloquearlo. Desde ese nivel (`level`, en `products`) sí lo piden, y quien
  no lo encuentra se da la vuelta en la puerta: cuenta como perdido y baja la fama. La hoja del día dice cuántos fueron.
  Valdrá igual para lo que venga, como la hidromiel.
- Es una habitación de empleados de 8 x 8 m, arriba del todo. El caldero cuesta 30, para poder comprarlo tras el primer día, y pide nivel 2.
- Solo se abre a la barra: la comida da la vuelta hasta la mesa. Por eso vale 12 y la cerveza, 5.
- **Ampliaciones:** 4 x 8 m a la izquierda, desde el nivel 5, por 250; y 8 x 4 m arriba, desde el nivel 6, por 500. Están en
  Terreno. Dejan sitio para lo que venga: adornos que suban la calidad.
- El caldero se mueve dentro de la cocina y sus ampliaciones, y no sale de ella.
- **Tamaño de los puestos:** los calderos, 4 x 2 m, con una encimera a cada lado; el horno, 3 x 2, con mesa para el pan; hidromiel y vino, 2 x 1.
  Al cargar una partida de cuando eran más pequeños, se apartan solos. Si no caben, se quitan adornos de cocina y se devuelve lo que costaron.
- **Un caldero por plato** (`most`). El usuario va por el nivel 8 con uno y le sobra. El motor admite más, y quien ya tuviera otro lo conserva o lo vende.
- **La cocina está abierta desde el principio, vacía**, en las dos tabernas. Lo que se compra es el caldero, en Cocina y barra: cuesta 30 y va en ella.
- Sin caldero, el trabajo de cocinar sale apagado.

## Hidromiel

- La segunda bebida, desde el nivel 6. Vale 10, y su barril cuesta 300. Quien lleva la barra sirve las dos.
- Su barril no cabe encima de la barra: la ocupan el de cerveza y los huecos de pedir. Va en el suelo,
  detrás de la barra y a 5 metros del otro, para no tocar uno por otro. Se puede mover dentro de esa zona.
- Se pide en la barra, como la cerveza. **Bebidas en la barra y comidas en la mesa**, siempre: lo que venga, igual.
- En la barra comparte los dos huecos y la cola con la cerveza. Simulado con 60 o 70 clientes, se van uno o dos por cola llena.

## Guiso de carne

- El segundo plato, desde el nivel 10. Vale 17 y tiene su propio caldero, que cuesta 400 y va en la cocina. Lo lleva quien se ocupa de las comidas.
- Gasta carne, que se compra aparte, a 65. Guisar son 11 segundos y salen 5 raciones (7 y 9).
- Simulado, sube lo que se gana de unos 1.000 a unos 1.400 al día, y la despensa cuesta unos 360.

## Clientes especiales

Desde el nivel 9. Como mucho uno al día, y no todos los días (`guests_chance`, 70 %). Nunca el mismo dos días seguidos; el primero es el crítico.

| Cliente | Qué hace | Qué puede hacer el jugador |
|---|---|---|
| Crítico | Su nota mueve la fama como 5 clientes. Con 80 % o más, mañana viene un 20 % más de gente; con menos de 60 %, un 20 % menos | Servirle rápido y bien, con el suelo limpio |
| Borracho | No pide: ensucia durante 25 segundos | Tocarlo para echarlo |
| Matón | Pide unos 90, más cuanta más gente venga. Si no se le paga en 25 segundos, mañana viene un 25 % menos de gente. No espanta a nadie | Tocarlo para pagarle |
| Gorrón | Come y se va despacio sin pagar | Tocarlo antes de que salga: paga el doble |
| Granjero | Si queda contento (70 %), deja una unidad de lo que menos haya en la despensa | Servirle bien. Es también quien trae el regalo de la cosecha |

- Se reconocen por el color, lo que llevan en las manos y un aro rojo en el suelo. Al entrar, un aviso arriba dice quién es y qué hacer, y otro cómo ha acabado.
- Con un círculo encima se pueden tocar: el personaje va hasta él y lo sigue si se mueve.
- El crítico, el gorrón y el granjero piden siempre comida: no dependen de la suerte de la cola. Los empleados también les sirven.
- Los clientes de más o de menos no vienen más seguidos: solo cambia cuántos son.
- Los números van en `guests`, en `rules.json`.

## La mudanza

- Los niveles 1 a 10 enseñan. Desde el 11 es la segunda parte, más difícil: solo trae empleados, bebidas y comidas.
- Con 80 de fama en el nivel 10 llega una carta. No caduca: sale al cerrar cada día y se queda en el tablón. Sin aceptarla no se pasa del 10.
- Al aceptar se pierden la taberna, el oro, los empleados y la despensa. No da oro cada día. Se empieza con 900 de oro y 30 de fama.
- **Cómo se cuenta:** al aceptar la carta, en cinco escenas: la taberna llena, que se ha quedado pequeña; la despedida, con todo en una carretilla; el solar,
  junto a la calzada real; cómo se la imagina, con nobles; y otra vez un barril y dos mesas. Se ve una vez y se puede saltar.
- Todo está desbloqueado y la gente pide de todo desde el primer día. Quien no encuentra lo suyo se va y baja la fama.
- **Otra forma:** la parcela es de 11 × 8 casillas, 44 × 32 m (la primera, 6 × 6). La barra está de frente, en el centro, y es más larga: 16 m, con un paso de 2 m en cada punta. El barril va en el centro y los cuatro huecos para pedir,
  a sus dos lados: se sirve casi sin andar. La cola, también de cuatro, queda entre ellos. El hidromiel y el vino, detrás, uno a cada lado. Detrás van la cocina y la despensa, y el salón las rodea en U según se compra.
  A la barra se entra solo por delante, por sus dos extremos. La despensa es una fila pegada a la pared derecha, y crece hacia el fondo. Otro suelo en la cocina y paredes con ventanas: en la skin, `floor_staff_2`, `wall_2`...
- Se empieza con 22 casillas y se llega a 88, la parcela entera. La primera llega a 36.
-  Por la calzada pasa gente con dinero: se cobra la mitad más (`prices`).
  Sin eso, con tan poca gente, la despensa y los sueldos se llevaban casi todo.
- El matón pide 1,2 de oro por cada cliente que se espera, para no arruinar a quien empieza.

| Nivel | Clientes, con fama media | Empleados | Fama para subir |
|---|---|---|---|
| 11 | 11 | 2 | 38 |
| 12 | 24 | 3 | 46 |
| 13 | 36 | 4 | 56 |
| 14 | 48 | 5 | 62 |
| 15 (vino) | 54 | 5 | 67 |
| 16 (pan) | 61 | 6 | 71 |
| 17 | 68 | 6 | 76 |
| 18 | 75 | 7 | 80 |
| 19 | 82 | 7 | 84 |
| 20 (Banquete real) | 90 | 8 | 88, y ver abajo |

- En un salón tan grande se anda más y se ensucia más. Por eso aquí caben 10 manchas antes de estar todo sucio (`stains_limit`), y no 6,
  y los niveles multiplican menos las manchas. Sin eso el ambiente no pasaba de 34 y era imposible llegar a la fama pedida.
- Los encargos también se pagan la mitad más aquí.
- Simulado con un jugador torpe: el 11 dura de 4 a 6 días, el 12, de 2 a 4, y el 13, unos 8. Nadie se arruina. Los niveles 15 a 20 se han simulado
  con el local ya montado: jornadas de 3 minutos y cuarto a 4 y pico, y de 1.600 a 3.400 de oro al día. Por ajustar jugando.
- Los locales van en `sites`, en `rules.json`. Se prueba sin jugar diez niveles con `tests/try_move.tscn`.

## Vino, pan y Banquete real

- **Vino (nivel 15):** 700 el botellero, detrás de la barra. Se vende a 20, lo más caro, pero solo da 8 botellas por caja de 110.
- **Pan (nivel 16):** 900 el horno, en la cocina. Tarda mucho en cocer, pero salen 10 panes de una vez. Se vende a 14 y se lleva a la mesa.
- La despensa del segundo local tiene ya su sitio para el vino y la harina, junto a lo demás.
- **Banquete real (nivel 20):** es el final de este local. Tras acabar dos días seguidos con 88 de fama, aparece en el tablón y espera
  hasta que se acepte, mientras no baje la fama. El tercer día hay que entregarlo entero; si falta algo, se vuelve a contar desde cero.
- Pide de todo a la vez: 24 cervezas, 14 estofados, 16 hidromieles, 14 guisos, 16 vinos y 20 panes. No paga oro: al entregarlo, la fama sube a 100.
- El usuario lo ha completado con 8 empleados y la dificultad le parece perfecta. Si algún día hay un tercer local más grande y difícil, el suyo será el banquete imperial.
- Simulado con 8 empleados de 9, la fama ronda 90 en el nivel 20, y con empleados de 7, 88.
- **El final:** al cumplirlo se ve la cena, en seis escenas: entra el rey; se sienta en su propio trono y el jugador le sirve estofado y cerveza, de lo que ya se vende; lo prueba
  en silencio; brinda y todos lo celebran; cuando se van, la última ronda es para el jugador y su equipo de verdad; y los días que han pasado.
  Un toque pasa de escena. Después se sigue jugando.
- Solo hay un rey y una reina, y son los únicos con corona: salen en el final y en ningún otro sitio.
- **El trono:** un adorno de 400, en Reformas, solo tras el final. No lo regala nadie: se pone de moda porque cenó allí el rey. Decora 12. Con un 8 %
  por cliente, si está libre, viene un noble (sin corona), pide plato de mesa y paga el triple. Si no hay ninguno, se toca y se sienta el jugador;
  mientras, no viene ningún noble. Con cualquier orden se levanta.

## Adornos de cocina

Suben la calidad de lo que se prepara. Solo caben en la zona de empleados, y se pueden repetir.

| Adorno | Mejora | Precio | Puntos | Nivel |
|---|---|---|---|---|
| Mesita de especias | Comidas | 90 | 1 | 4 |
| Botellero | Bebidas | 90 | 1 | 4 |
| Mesa de cortar | Comidas | 220 | 3 | 5 |
| Mesa de catas | Bebidas | 220 | 3 | 5 |
| Tajo de carnicero | Comidas | 160 | 2 | 5 |
| Tina de agua fresca | Bebidas | 160 | 2 | 5 |
| Fregadero de piedra | Comidas | 160 | 2 | 5 |
| Tendedero de hierbas | Comidas | 160 | 2 | 6 |
| Alacena | Comidas | 290 | 4 | 7 |
| Jarrero | Bebidas | 290 | 4 | 7 |

- Con todos los puntos que espera el nivel (`improve`: 2, 4, 6, 7, 8, 9 y 10 en los niveles 4 a 10) la calidad sube un 25 % (`improvement`).
  Se suma a la del puesto y a la habilidad de quien prepara, y también sube el precio.
- Simulado en el nivel 6, al día: un cocinero de 9 cobra 20 más que uno de 1 y deja unos 50 limpios más. Uno de cada adorno deja unos 80 más,
  y se paga en una semana. Con adornos y cocinero de 4, subirlo a 9 solo cubre su sueldo.

## Raciones

- Los puestos se llenan y se gastan. Una barra encima enseña lo que queda; en rojo, si es poco. Siempre continua, sin divisiones.
- **Caldero:** 12 segundos para guisar 5 raciones (7 y 9 al mejorarlo). Después solo hay que llenar el plato. El primer día está vacío; luego guarda lo que sobró ayer, también antes de tener despensa.
- **Hidromiel:** 10 botellas (14 y 18). Cambiar el barril son 5 segundos.
- **Barril:** 12 cervezas (16 y 20 al mejorarlo). Cambiarlo son 2 segundos, más ir a por otro. Solo amanece lleno el primer día; luego, con lo que quedó.
- Si se deja a medias, se sigue luego por donde iba, y puede seguir otro. Mientras tanto se ve vacío.
- Al llenarlos, el círculo es blanco y enseña el caldero o el barril; al servir, es dorado y enseña el plato o la jarra.
- El trabajo de cocina guisa y también lleva los platos. No hace falta separarlos: quien esté parado ayuda.
- Hasta el nivel 7 los puestos se llenan gratis, pero también hay que ir a la despensa a por ello. Después, ver «Despensa».

## Construcción con imágenes

- **Mesas:** detrás de cada silla queda un metro libre para pasar (`SEAT_BACK`). Por los lados sin sillas se pueden juntar y hacer una grande. Las mesas de una partida anterior se quedan donde estén hasta que se muevan.
- **Cancelar:** lo recién comprado se puede devolver por todo lo pagado mientras siga elegido y no se mejore.
- **Vender:** después se recupera la mitad (`resale`), mejoras incluidas. El botón es rojo, con la señal de prohibido, y pide un segundo toque. No se puede vender la última
  mesa, el último caldero, el barril ni lo fijo.

Reformas empieza con cuatro secciones, y cada una abre su barra. La flecha vuelve a la lista. Tocar un mueble del local lo
elige desde cualquier sitio, menos en Terreno. Una sección sin nada que ofrecer sale apagada.

| Sección | Qué tiene |
|---|---|
| Cocina y barra | Los calderos. El barril de hidromiel y los adornos de cocina. Antes de su nivel, se ven con el nivel que piden |
| Salón | Mesas y adornos |
| Terreno | Zonas, con su precio sobre la parcela. También las ampliaciones de la cocina y la despensa |
| Mejorar | Barril, calderos, bebidas y horno, con una flecha. Dan más raciones y calidad, y se ve: cada nivel añade cosas al puesto. También van más rápido, pero no se dice |

Cada cosa en venta enseña su modelo y su precio, sin nombre. Las fotos salen solas de los modelos de la skin
(`ui/thumbnail.gd`). Los iconos de `ui/icons` son propios y valen para cualquier skin.

## Hacia dónde crece (sin programar)

Dicho por el usuario:

- Se empieza solo con cerveza. La barra no hace falta alargarla: quien sirve casi no se mueve. Más larga, en niveles altos.
- Para dar comida hay que comprar un fogón, y necesita más sitio a lo ancho, quizá su propia habitación.
- El local se amplía hacia la derecha y hacia abajo. Arriba queda la cocina.
- Cambiar de trabajo a un empleado debe costar más que un par de toques. Hecho: solo antes de abrir.
- Un segundo plato: primero lo descartó y luego lo propuso para el nivel 10. Hecho: ver «Guiso de carne».

Propuesta, por confirmar:

1. **Cocina:** hecha, ver «Cocina».
2. **Tablón:** hecho, con empleados y pregonero. Ver «Hoja del día y tablón».
3. **Encargos:** hechos, ver «Encargos».

## Sonido

- **Música:** una para el menú, otra para el tablón y dos que se turnan en la jornada. Subir de nivel y el banquete final tienen la suya.
- **Efectos:** botones, papeles, comprar, colocar, abrir y cerrar la puerta, servir, cobrar, clientes que se van, clientes especiales, y fin del día: alegre aunque no se suba, porque toca comprar mejoras.
- **Con el local lleno:** servir solo suena cuando lo hace el jugador, y las monedas, como mucho, cada 0,6 segundos. Nada de metal ni cristal: cansa.
- **De fondo:** el murmullo crece con la gente. El caldero, el horno, los barriles y la escoba suenan mientras alguien los usa. En pausa se callan; la música sigue.
- **Volumen:** música y efectos por separado, en Ajustes y en la pausa. Vale para todas las partidas.
- **Vibración:** al subir de nivel, al ampliar el local y cuando llega un cliente especial. Al cobrar no: sería demasiado. Se quita junto a los volúmenes.
- **Pregonero:** casaca roja, tricornio, campana y pergamino, para no confundirlo con un cliente.

## Despensa

Se compra desde el nivel 7. Hasta entonces es gratis e infinita, pero se va igual a por las cosas (`GameState.day_pantry`).

| Se compra | Precio | Llena |
|---|---|---|
| Cerveza | 36 | El barril de cerveza |
| Verduras | 45 | El caldero de estofado |
| Hidromiel | 70 | El barril de hidromiel |
| Carne | 65 | El caldero de guiso, desde el nivel 10 |

- Cada vez que se llena un puesto se gasta una unidad. Si el día acaba a medias, vuelve.
- **Hay que ir a por ello.** Un toque en el puesto vacío basta: el personaje pasa por la despensa, coge el barril o los ingredientes
  y los lleva. Si se le desvía, los sigue llevando encima. Los empleados hacen lo mismo, y nunca van dos a por lo mismo.
- Como se anda, llenar cuesta menos (`supplied_seconds`): el barril, 2 segundos en vez de 4; el de hidromiel, 2,5 en vez de 5; guisar, 9 en vez de 12.
- En la despensa se ve lo que queda: los barriles desaparecen y las cajas se vacían.
- Se compra en el tablón, antes de abrir. Lo comprado hoy se puede devolver por lo que costó. «Llenar todo» la llena de lo que aquí se usa.
  Si no llega el oro, compra lo que se pueda, empezando por lo que menos queda, y el botón dice cuánto se gasta. Así cuesta quedarse bloqueado.
- **A mitad del día no se puede comprar.** Si algo se acaba, quien lo quería se va enfadado, y los que vengan a por ello también.
- Los puestos guardan sus raciones de un día a otro. El primer día la despensa se regala llena.
- Caben 4 de cada cosa. La esquina de delante la amplía a 8, por 300.
- **Si te arruinas:** sin raciones, sin despensa y sin oro para una sola unidad, un papiro cuenta que la cosecha ha sido abundante y te
  regalan un barril de cerveza y comida para un puchero (`gift`, en `supplies`). Sin deudas y sin «game over», y las veces que haga falta.
  Simulado: con hasta cuatro empleados basta un regalo para volver a crecer. Con seis muy hábiles (267 al día de sueldos) no se sale:
  hay que despedir a alguien. Es el castigo por gestionar mal, y el papiro lo insinúa: «Quizás tengas demasiados empleados» sale si los
  sueldos de un día pasan de lo que vale lo regalado.
- Simulado: se gastan de 200 a 270 al día, cerca de la cuarta parte de lo que se gana. El oro ya no se acumula tan deprisa.
- Las compras van en `supplies`, en `rules.json`, y lo que cabe, en `storage`, en cada mueble de la despensa.

## Ritmo

Simulado con un jugador que tarda segundo y medio en decidir cada cosa. Los minutos son de juego, sin contar los menús.

| Momento | Cuándo |
|---|---|
| Nivel 2, y caldero comprado | Día 1, minuto 1 |
| Nivel 3 | Día 4, minuto 5 |
| Nivel 4 | Día 7 a 9, minuto 11 a 15 |
| Nivel 5 | Día 16, minuto 35, en una de las dos partidas. La otra no puso más mesas y no llegó en 24 días |
| Nivel 6 | Con las partidas del usuario, en uno o dos días. Al llegar baja la fama a 50 y se recupera en unos diez |
| Nivel 7 | Con las partidas del usuario, de cuatro a ocho días después del 6 |
| Nivel 8 | De seis a ocho días después del 7, con la despensa bien llevada; una de las dos partidas no llegó en ocho |

- La jornada va de 1 minuto en el nivel 1 a unos 2 y medio en el 4. Del 5 al 8 dura unos 3 minutos (3:20 en el 8), y debería crecer
  despacio hasta unos 4 en el 20. Se ajusta con el número de clientes, no con lo seguidos que vienen: eso sube la dificultad.
- Oro por jornada: 35 al empezar y, en el nivel 4, unos 280 con empleados y ocho asientos, menos unos 110 de sueldos.

## Publicar

El plan, las normas de las tiendas y cómo ganar algo sin estropear el juego: `docs/PUBLICAR.md`.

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

Para más adelante: otro local, clientes especiales, decoración, ingredientes.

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

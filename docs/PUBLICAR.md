# Plan para publicar

Normas consultadas el 2-1-2027, con sus enlaces al final. Lo marcado con (?) no está comprobado: mirarlo al llegar a ese paso.
Nada de esto está programado. Lo que hay que decidir está en «Decisiones».

## Lo que dicen las normas

| Idea | ¿Se puede? |
|---|---|
| Desbloquear velocidad por dejar una reseña | **No.** Google prohíbe dar algo a cambio de una reseña, y puede retirar el juego. Apple tampoco deja pedir reseñas a cambio de funciones [1] [2] |
| Pedir una reseña sin dar nada | Sí, con la ventana oficial de Google: de vez en cuando, sin preguntar antes «¿te gusta?» y sin un botón que la abra [3] |
| Un anuncio voluntario que da velocidad unos días | **Sí.** El jugador tiene que aceptarlo antes, sabiendo qué gana, y el premio solo puede servir dentro del juego [4] |
| Publicar directamente | No con una cuenta personal nueva: antes, una prueba cerrada con 12 personas apuntadas 14 días seguidos [5] |

## Paso 1. Equilibrar (ahora)

1. Jugar dos partidas enteras, apuntando por cada nivel: días que ha costado, oro al subir y si ha habido un rato aburrido.
2. Dárselo a 3 o 5 amigos sin explicarles nada. Si se puede, mirar cómo juegan el primer día sin ayudarles.
3. Preguntas para ellos:
   - ¿En qué momento no sabías qué hacer?
   - ¿Hasta qué nivel has llegado y por qué lo dejaste?
   - ¿Qué es lo que más te ha gustado? ¿Y lo más pesado?
   - ¿Iba lento en tu móvil? ¿Cuál es?
4. Corregir. No se sigue hasta que alguien llegue al nivel 5 sin preguntar nada.

## Paso 2. Preparar la tienda

- **Nombre.** Se decide antes que nada: sale en el icono, el menú, la ficha y las capturas.
- **Identificador.** Ahora es `com.insertnothing.taberna`. No se puede cambiar una vez publicado (?).
- **Cuenta de Google Play.** 25 $ una sola vez, con documento de identidad y tarjeta a tu nombre [6]. La creas tú. Mirar qué datos tuyos quedan a la vista (?).
- **Clave de firma.** La creas y la guardas tú, con copia fuera del ordenador. Nunca en GitHub.
- **Formato.** Google pide un `.aab`, que en Godot necesita activar Gradle [7]. Y apuntar a Android 16 (API 36); en agosto de 2027 pedirán la 37 [8].
- **Política de privacidad.** Obligatoria aunque no se recoja nada: una página web, y un enlace dentro del juego. También el formulario de seguridad de los datos [9].
- **Ficha.** Textos en español e inglés, icono, imagen de cabecera, capturas y un vídeo corto.
- **Edad.** Hay un cuestionario, y se sirve alcohol: no presentarlo como un juego para niños (?).

## Paso 3. Prueba cerrada

- Reunir a unas 20 personas, no 12: si alguien se va y vuelve, sus 14 días empiezan otra vez [5].
- Google también mira si los probadores usan el juego de verdad.
- Sale una versión nueva a mitad de la prueba con lo que hayan dicho.

## Paso 4. Llegar a más gente

Por orden de lo que más aporta para el esfuerzo que pide:

1. **Que el primer día enganche.** De nada sirve traer gente que se va.
2. **La ficha.** La primera captura debe ser la taberna grande llena. En el nombre, una palabra que se busque: «taberna», «tavern».
3. **Vídeos cortos** de 10 a 15 segundos (TikTok, Shorts, Reels): la taberna vacía que se llena, el antes y el después de una cocina, el Banquete. Uno por semana.
4. **Comunidades:** itch.io, con la versión de Android gratis, y los foros de Godot y de juegos tranquilos. Enseñar cómo se hizo, no pedir descargas.
5. **Más idiomas.** Portugués, francés y alemán. Los textos ya van aparte, pero alguien tiene que revisarlos.
6. **iPhone**, solo si en Android funciona: pide un Mac y una cuenta de pago al año (?).

Lo que nos diferencia, para decirlo siempre igual: sin esperas, sin anuncios, sin conexión, y tú colocas cada mueble.

## Paso 5. Dinero, sin estropear el juego (más adelante)

Decidido: por ahora, sin anuncios ni pagos. Los probadores y el estreno llevan las tres velocidades para todos. Esto queda apuntado para cuando haya gente.

Reglas que proponemos no romper nunca:

- Nada que se pague da oro, fama, calidad ni empleados.
- Ningún anuncio sale solo. Nunca a mitad de la jornada.
- El juego entero se puede acabar gratis.

| Forma | Cómo sería | Opinión |
|---|---|---|
| Anuncio voluntario | Ver uno da algo de aspecto: un color o un adorno | La mejor: no da ventaja |
| Pago único «Apoya al estudio» | Algún color o adorno propio, y las gracias en los créditos | Bien, junto con la anterior |
| Anuncios entre jornadas | Salen solos al acabar el día | No: cansan y estropean la ficha |
| Vender oro | | No: es pagar por ganar |

Los anuncios tienen un coste:

- Hay que pedir permiso de datos en Europa [10], cambiar la política de privacidad y usar internet.
- Hace falta un añadido de terceros para Godot. Hay quien cuenta fallos justo con estos anuncios en un móvil real [11]: probarlo pronto.
- Con pocos jugadores dan muy poco. No merece la pena hasta tener gente.

Como el ×2 ya será de todos, no se quita después: quien lo tenía se enfadaría. Si un día hay anuncios o pago, el premio tiene que ser algo nuevo:
un color de dueño o un adorno especial, por ejemplo.

## Decisiones

- Decidido: se llama **Última Ronda**, y **Last Round Tavern** en inglés. Falta mirar a fondo que no esté cogido.
- Decidido: sin anuncios por ahora, y ×1, ×1,5 y ×2 para todos.

### Nombres

| Español | Inglés | Por qué |
|---|---|---|
| **Última Ronda** | Last Round Tavern | Ya se dice al cerrar la puerta. Corto y se recuerda |
| Jarra y Fama | Mugs & Fame | Es lo que se hace: servir y ganar fama |
| La Jarra de Oro | The Golden Mug | Suena a nombre de taberna |
| De Taberna en Taberna | Tavern to Tavern | Cuenta la mudanza |

El elegido es **Última Ronda**, con «Gestiona tu taberna» detrás en la ficha.
Una búsqueda rápida de los tres primeros en español no encontró juegos con ese nombre. En inglés hay que tener cuidado: en Steam ya hay un juego de llevar un bar que se llama [Last Call](https://store.steampowered.com/app/5374650/). Por eso gusta más «Last Round», aunque no sea la traducción exacta.
«Last Round» no ha salido como juego de bar ni de taberna. Solo lo usa de apellido uno de lucha, [Dead or Alive 6 Last Round](https://store.steampowered.com/app/4144680/DEAD_OR_ALIVE_6_Last_Round/): llevar siempre «Tavern» detrás.
Buscarlos todos en Google Play, en la App Store y en el registro de marcas antes de decidir.

## Fuentes

1. [Reseñas e instalaciones, Google Play](https://support.google.com/googleplay/android-developer/answer/9898684?hl=en)
2. [Normas de revisión de Apple, 3.2.2](https://developer.apple.com/app-store/review/guidelines/)
3. [Reseñas dentro del juego](https://developer.android.com/guide/playcore/in-app-review)
4. [Anuncios con premio, AdMob](https://support.google.com/admob/answer/7313578?hl=en)
5. [Prueba cerrada en cuentas nuevas](https://support.google.com/googleplay/android-developer/answer/14151465?hl=en)
6. [Empezar con Play Console](https://support.google.com/googleplay/android-developer/answer/6112435?hl=en)
7. [Exportar a Android con Godot](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html)
8. [Nivel de API](https://support.google.com/googleplay/android-developer/answer/11926878?hl=en-GB) y [el cambio de 2027](https://developer.android.com/blog/posts/google-play-adaptive-quality-standards)
9. [Datos del usuario](https://support.google.com/googleplay/android-developer/answer/10144311?hl=en) y [formulario de seguridad](https://support.google.com/googleplay/android-developer/answer/10787469?hl=en)
10. [Permiso de datos en Europa](https://support.google.com/admob/answer/13554116?hl=en)
11. [Fallo con anuncios con premio en Godot](https://forum.godotengine.org/t/godot-admob-rewarded-ad-fails-on-android-with-err-connection-refused/143826)

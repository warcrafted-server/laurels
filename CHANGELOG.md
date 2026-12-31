# Changelog

Notas de cada versión en español e inglés. Formato [Keep a Changelog](https://keepachangelog.com/es-ES/1.1.0/) y versionado [SemVer](https://semver.org/lang/es/). Se genera con `python tools/notas_release.py --changelog` a partir de `docs/notas/`; no se edita a mano.

## [Sin publicar]

## [0.10.0] - 2026-12-31

### English

#### Added
- "Share achievements" button in the achievements page, next to the search box: it gives you the link to appear in the website's ranking.

#### Changed
- Shorter names in the options, so none is cut off.

### Español

#### Añadido
- Botón «Compartir logros» en la página de logros, junto al buscador: te da el enlace para salir en la clasificación de la web.

#### Cambiado
- Nombres más cortos en las opciones, para que ninguno salga cortado.

## [0.9.0] - 2026-12-31

### English

#### Added
- The first time you log in, a small window shows where your achievements are. It appears once per account and never in combat.
- Achievement ranking: if you want, your achievements travel in the Explorer's Diary link and you appear in the website's ranking. Nothing is sent on its own, and your name is only shown if you choose to.

### Español

#### Añadido
- La primera vez que entras, una ventana pequeña te enseña dónde están tus logros. Sale una sola vez por cuenta y nunca en combate.
- Clasificación de logros: si quieres, tus logros van en el enlace del diario del explorador y sales en la clasificación de la web. Nada se envía solo y tu nombre solo se ve si tú lo eliges.

## [0.8.0] - 2026-12-31

### English

#### Added
- Missing rare creatures: when we know where one has been seen, click it inside the achievement to go there. If it is not there, you are taken to the next known place.
- Laurels writes down where you see the rare creatures of the achievements, and guides you there from then on.
- Explorer's Diary, the same one as in our other addons: what you discover is noted, and you can share it so everyone gets better data. It is in the minimap button menu and in the options, where it can be turned off.

### Español

#### Añadido
- Raros que te faltan: si sabemos dónde se ha visto uno, púlsalo dentro del logro para ir hasta allí. Si no está, te lleva al siguiente sitio conocido.
- Laurels apunta dónde ves los raros de los logros y desde entonces te guía hasta ellos.
- Diario del explorador, el mismo de nuestros otros addons: se apunta lo que descubres y puedes compartirlo para que todos tengan mejores datos. Está en el menú del botón del minimapa y en las opciones, donde se puede apagar.

## [0.7.1] - 2026-12-31

### English

#### Changed
- With Trailwise 0.5.6 or later, every area you mark is one more stop of its route, with the icon of the achievement. You can mark several, and your quest route goes on.
- They are kept when you log out, and removed as soon as you discover them.

#### Fixed
- The area you marked could not be seen on the world map or in Trailwise's list of stops.

### Español

#### Cambiado
- Con Trailwise 0.5.6 o posterior, cada zona que marcas es una parada más de su ruta, con el icono del logro. Puedes marcar varias, y la ruta de misiones sigue.
- Se conservan al salir del juego y se quitan en cuanto las descubres.

#### Corregido
- La zona marcada no se veía en el mapa del mundo ni en la lista de paradas de Trailwise.

## [0.7.0] - 2026-12-31

### English

#### Added
- Click a missing area in an exploration achievement to go there, or the Go button on a dungeon achievement to reach its entrance. It uses the game's map pin, or Trailwise if you have it. Click again to remove it; it also goes away once you get there.

### Español

#### Añadido
- Pulsa una zona que te falte en un logro de exploración para ir hasta ella, o el botón «Ir» de un logro de mazmorra para llegar a la entrada. Usa la marca del mapa del juego, o Trailwise si lo tienes. Otro clic la quita, y también desaparece al llegar.

## [0.6.0] - 2026-12-31

### English

#### Added
- Exploration routes: with Trailwise installed, pending exploration achievements have a Route button that guides you through the areas you are missing, nearest first. Without Trailwise nothing changes.

### Español

#### Añadido
- Rutas de exploración: si tienes Trailwise, los logros de exploración pendientes llevan un botón «Ruta» que te guía por las zonas que te faltan, empezando por la más cercana. Sin Trailwise no cambia nada.

## [0.5.0] - 2026-12-31

### English

#### Added
- Places you still need are announced too: an undiscovered area of an exploration achievement (with its distance and direction), a dungeon whose boss you still have to defeat, and a city where something is left to do. Each place, once a day.
- Players count as well: an enemy of a class or race you still need, and, with Handfuls of Rose Petals in your bags, the race and class still missing for Fistful of Love. Their tooltip says so too.

#### Changed
- The nearby notice has two boxes in Options → AddOns → Laurels: one for creatures, objects and players, and one for places.

### Español

#### Añadido
- También avisa de los lugares que te faltan: una zona sin descubrir de un logro de exploración (con la distancia y el rumbo), una mazmorra con un jefe que aún no has derrotado y una ciudad donde te queda algo por hacer. Cada lugar, una vez al día.
- Los jugadores también cuentan: un enemigo de una clase o raza que te falta y, si llevas puñados de pétalos de rosa en la bolsa, la raza y clase que te quedan para Puñado de amor. Su recuadro del ratón también lo dice.

#### Cambiado
- El aviso de lo que está cerca tiene dos casillas en Opciones → AddOns → Laurels: una para criaturas, objetos y jugadores, y otra para lugares.

## [0.4.0] - 2026-12-31

### English

#### Added
- Something you need is nearby: when a critter, a rare or an object that counts towards one of your unfinished achievements is close, a small, silent notice tells you what it is and which achievement it is for, and a mark pulses above the creature so you can find it. Once per kind and zone, at least a minute apart, and never in combat or in dungeons. Creatures are noticed when the game shows their nameplate. It can be turned off in Options → AddOns → Laurels.

### Español

#### Añadido
- Lo que te falta está cerca: cuando tienes cerca una alimaña, un raro o un objeto que cuenta para un logro a medias, un aviso pequeño y sin sonido te dice qué es y para qué logro, y una marca parpadea encima de la criatura para que la encuentres. Una vez por tipo y zona, con un minuto como mínimo entre avisos, y nunca en combate ni en mazmorras. Las criaturas se detectan cuando el juego enseña su placa de nombre. Se quita en Opciones → AddOns → Laurels.

## [0.3.0] - 2026-12-31

### English

#### Added
- Tooltips tell you what counts: hover a creature, an item or something in the world and, if you still need it, you see which achievement it is for, how far along you are and what to do. It covers critters, rares, dungeon and raid bosses, food and drink you haven't tried, mounts, books and holiday items. It can be turned off in Options → AddOns → Laurels.
- Latest progress: the front page now shows, next to your recent achievements, the last steps you took towards the ones you are still working on: what you did, for which achievement and how far along you are. The full list is on the left, under Summary, and it starts counting with this version.
- A small, silent notice when something you do counts towards an achievement. It can be turned off in the same options.

#### Fixed
- Three drinks now count towards "It's Happy Hour Somewhere", among them the Filled Festive Mug from New Year's Eve.
- Categories in the list on the left can be closed again, with another click or with their minus sign.
- Target markers set by macros and other addons (/tm) are no longer blocked because of this one.

### Español

#### Añadido
- El recuadro del ratón dice lo que cuenta: al pasar por una criatura, un objeto o algo del mundo que aún te falta, ves para qué logro es, cuánto llevas y qué hay que hacer. Sirve con alimañas, raros, jefes de mazmorra y banda, comida y bebida que no has probado, monturas, libros y objetos de los festivales. Se quita en Opciones → AddOns → Laurels.
- Últimos progresos: la portada enseña, junto a tus logros recientes, los últimos pasos hacia los que tienes a medias: qué has hecho, para qué logro y cuánto llevas. La lista entera está a la izquierda, debajo de Resumen, y empieza a contar con esta versión.
- Un aviso pequeño y sin sonido cuando algo que haces cuenta para un logro. Se quita en las mismas opciones.

#### Corregido
- Tres bebidas ya cuentan para «Es la hora feliz en algún lugar», entre ellas la jarra festiva llena de Nochevieja.
- Los apartados de la lista de la izquierda se pueden volver a cerrar, con otro clic o con su signo menos.
- Las marcas de objetivo de macros y de otros addons (/tm) ya no se bloquean por culpa de este.

## [0.2.0] - 2026-12-31

### English

#### Added
- Rare creatures: a series for defeating 10, 25, 50, 100 and 200 different ones, and an achievement for each zone with the list of its rares. They count from this version on.
- "Someone Has to Love Them": show some /love to snakes, rats, roaches and the other vermin missing from the squirrels achievement.

#### Fixed
- The last line of an open achievement no longer touches the edge.

### Español

#### Añadido
- Criaturas raras: una serie por derrotar a 10, 25, 50, 100 y 200 distintas, y un logro por zona con la lista de sus raros. Cuentan a partir de esta versión.
- «Alguien tenía que quererlas»: muestra tu /amor a culebras, ratas, cucarachas y demás alimañas que no están en el logro de las ardillas.

#### Corregido
- La última línea de un logro abierto ya no roza el borde.

## [0.1.0] - 2026-12-31

### English

#### Added
- First version: the Achievements and Statistics pages, as two new tabs in the Legacy window or in a window of their own.
- 324 achievements in their original categories, with their points, what is left for each one, a search box and a filter.
- Your character's statistics, sorted by category, with search.
- A toast when you earn an achievement. Click it to open that achievement.
- Whatever you had already done is recognised the first time you log in.
- Minimap button, options in the game's own settings, and "About" with what is coming next.
- English and Spanish.

### Español

#### Añadido
- Primera versión: las páginas de Logros y Estadísticas, como dos pestañas nuevas en la ventana de Legado o en una ventana propia.
- 324 logros en sus categorías originales, con sus puntos, lo que falta para cada uno, buscador y filtro.
- Las estadísticas de tu personaje, ordenadas por categorías y con buscador.
- Aviso al conseguir un logro. Un clic en él abre ese logro.
- Lo que ya habías hecho se reconoce la primera vez que entras.
- Botón del minimapa, opciones en los ajustes del juego y «Acerca de» con lo que viene.
- Inglés y español.

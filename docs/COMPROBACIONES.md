# Comprobaciones manuales en juego

Una sección por versión. Márcala cuando se haya probado en el juego y anota el resultado en la columna «Probada» de `docs/PUBLICACIONES.md`.

## 0.10.0

Sin archivos nuevos: basta con `/reload`.

- [ ] «Compartir logros» se ve junto al buscador en el resumen y en cualquier categoría, sin tapar los puntos ni el filtro.
- [ ] Al pulsarlo se abre la página para compartir, por delante de los logros.
- [ ] En las opciones ningún nombre sale cortado.

## 0.9.0

Con archivos nuevos: hay que cerrar y volver a abrir el juego.

- [ ] Unos segundos después de entrar sale la ventana «Tus logros están en la ventana de Legado», con el dibujo entero y sin textos cortados. Se cierra con Escape y con la X.
- [ ] «Ver mis logros» abre los logros y «Entrar en el ranking» abre la página para compartir.
- [ ] No vuelve a salir con `/reload` ni con otro personaje.

## 0.8.0

Con archivos nuevos: hay que cerrar y volver a abrir el juego.

- [ ] Abrir un logro de «Rarezas» pendiente: los raros con sitio conocido llevan chincheta y un clic lleva hasta allí; los demás dicen que aún no se sabe dónde aparecen.
- [ ] Al ver un raro sin sitio conocido (placa, objetivo o aviso del minimapa), su línea pasa a llevar chincheta.
- [ ] Tras unos segundos en el sitio sin que esté, la marca pasa al siguiente. Mientras se pelea con él, no se mueve.
- [ ] Al derrotarlo, la marca se quita.
- [ ] El diario del explorador se abre desde el menú del minimapa y desde las opciones.

## 0.7.1

Con Trailwise 0.5.6 y su ruta de misiones encendida:

- [ ] Clic en una zona que falta: sale en el mapa y en la lista de paradas de Trailwise, con el icono del logro y su nombre.
- [ ] Marcar una segunda zona no quita la primera.
- [ ] Se quita sola al descubrirla, con otro clic en el logro o desde Trailwise.
- [ ] Tras `/reload` siguen todas.

## 0.7.0

- [ ] Abrir un logro de exploración pendiente: cada zona que falta lleva una chincheta. Un clic lleva hasta ella y se queda en dorado; otro clic la quita.
- [ ] Al descubrirla, la marca desaparece sola.
- [ ] Un logro de mazmorra pendiente lleva el botón «Ir» bajo el escudo y lleva a la entrada; al llegar se quita.
- [ ] Con Trailwise desactivado, lo mismo pero con la marca del mapa del juego. Si el jugador pone otra marca, no se toca.

## 0.6.0

Con los archivos nuevos hay que cerrar y volver a abrir el juego. Con Trailwise activo.

- [ ] Un logro de exploración pendiente del continente en el que estás lleva el botón «Ruta» bajo el escudo; en otro continente sale apagado y el recuadro dice por qué.
- [ ] Al pulsarlo, la flecha y el camino van a la zona más cercana que falta; al descubrirla, pasa sola a la siguiente.
- [ ] Con la ruta de misiones encendida no se pisan: al pulsar «Parar ruta» vuelve la de misiones.
- [ ] «Parar ruta» también está en el menú del botón del minimapa.
- [ ] Al salir y volver a entrar, la ruta sigue.
- [ ] Sin Trailwise no hay botón ni errores.

## 0.5.0

Con los archivos nuevos hay que cerrar y volver a abrir el juego.

- [ ] Acercarse a una zona sin descubrir de un logro de exploración: sale «<zona> cerca», con las yardas y el rumbo, y el rumbo es el bueno.
- [ ] Al descubrirla no vuelve a avisar. Con muchas seguidas no molesta (un minuto entre avisos).
- [ ] Puerta de una mazmorra con el jefe pendiente: sale su nombre y el logro.
- [ ] Ciudad donde falta pescar para «El diplomático pescador», si se sabe pescar.
- [ ] La casilla de los lugares los quita sin quitar los de criaturas.

## 0.4.0

Con el archivo nuevo hay que cerrar y volver a abrir el juego.

- [ ] Conejo o ardilla sin hacer, con las placas de nombre puestas (tecla V) y sin pasarle el ratón ni seleccionarlo: sale «Conejo cerca» y la marca encima. Si no sale nada, las alimañas no tienen placa y solo valdrá con raros y objetos.
- [ ] Al hacerle /amor, la marca se va y no vuelve a avisar.
- [ ] Un raro pendiente: avisa al salir en el minimapa o con su placa.
- [ ] Jarra festiva: al ponerse justo delante sale el aviso.
- [ ] En combate, en vuelo y en mazmorra, nada.
- [ ] No molesta: un minuto entre avisos y una vez por tipo y zona.
- [ ] La marca no tapa la placa ni se queda los clics; la casilla de las opciones quita las dos cosas.

## 0.3.0

Con el archivo nuevo hay que cerrar y volver a abrir el juego.

- [ ] Alimaña sin hacer: el recuadro dice el logro y el gesto; después de hacerlo ya no sale.
- [ ] Criatura rara: sale el logro de su zona y el escalón de la serie.
- [ ] Jarra festiva en la mesa y barril (Ventormenta, Nochevieja): sale «Es la hora feliz en algún lugar». Al beber la llena sube el contador y deja de salir. Es la prueba de que los objetos del mundo se reconocen.
- [ ] Comida y bebida de la bolsa sin probar.
- [ ] Jefe de mazmorra pendiente; dentro, en combate, sin errores.
- [ ] Con AllRounder u otros addons que escriben en el recuadro: salen los dos, sin líneas repetidas.
- [ ] La casilla de las opciones lo quita y lo pone.
- [ ] Portada: dos columnas sin textos apretados; al beber algo nuevo sale arriba en «Últimos progresos» y como aviso pequeño.
- [ ] «Últimos progresos», debajo de Resumen: la lista entera; un clic abre el logro.
- [ ] El aviso pequeño no tapa nada ni se queda los clics; su casilla lo quita.
- [ ] Los apartados de la izquierda se cierran con otro clic y con su signo.

## 0.2.0

Probada en el juego por el usuario el 31-12-2026 con la copia de desarrollo: «funciona bien». Sin desglose por puntos:

- [ ] Logros → Exploración → Criaturas raras: la serie de 10 a 200 y una lista por zona, sin textos cortados.
- [ ] Al matar un raro sube la serie y se marca en la lista de su zona; matarlo otra vez no suma en la serie.
- [ ] «Alguien tenía que quererlas»: /amor a una culebra o una rata la marca.

## 0.1.0

Vista en el juego el 31-12-2026 (antes de la auditoría): carga, pestañas en la ventana de Legado, páginas de Logros y Estadísticas. Lo demás, pendiente.

### Lo que ve todo el mundo

- [ ] Al entrar por primera vez sale un solo mensaje con los logros que ya se tenían, sin una lluvia de avisos.
- [ ] La ventana de Legado tiene las pestañas Logros y Estadísticas a la derecha; al pulsarlas cambia la página y al volver a las de Blizzard todo sigue en su sitio.
- [ ] Un personaje sin legado abre la ventana propia con un clic en el botón del minimapa.
- [ ] Categorías, subcategorías, buscador (también sin acentos) y filtro; ningún texto cortado.
- [ ] Al pulsar un logro se despliega con lo que falta.
- [ ] El recuadro del botón del minimapa acaba en «Addon: Laurels» o lleva el nombre por título; clic derecho, menú.
- [ ] Esc → Opciones → AddOns → Laurels: botón del minimapa, avisos y «Lo que viene».
- [ ] En combate no da errores.

### Lo que cuenta el addon y solo se puede confirmar jugando

- [ ] Aviso al conseguir un logro, con su sonido (12891).
- [ ] Mazmorra: el jefe final suma una vez y solo una.
- [ ] Pesca: ciudad, banco de peces y restos flotantes.
- [ ] Libros leídos, tiradas de 100 y de 1, caída de más de 65 metros.
- [ ] Cuenca de Arathi: recursos de los dos equipos leídos del marcador.
- [ ] Garganta Grito de Guerra: capturas y devoluciones de bandera propias.
- [ ] Valle de Alterac: victoria con el capitán vivo.

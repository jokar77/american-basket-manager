# Modo Jugador: progresión entre carreras (diciembre de 2026)

Propuesta acordada con el dueño. El ciclo actual (simular 1, 2 o 3 años,
decisiones rápidas, retiro) permanece. No hay un modo Retos aparte: los
retos son logros. El techo sigue oculto.

## Entregas

1. Base de estadísticas y catálogo de metas individuales/globales. Una
   foto por carrera, no sumar al volver a abrir. Una carrera nueva debe tener
   una identidad única, aunque reutilice la misma ranura/nombre. Puntos,
   asistencias, rebotes, anillos, MVP, All-Star y salarios ya cobrados se
   leen de los historiales existentes; las carreras y nacionalidades se
   cuentan al retirarse. Guardar la foto cada temporada cerrada, incluso las
   simuladas sin diálogo, y al retiro; rescatar las ranuras existentes al
   abrir o antes de borrar. Borrar una ranura no borra el historial global.
2. Persistencia SQLite en el registro compartido; migración aditiva y
   coordenada con las ramas de Entrenador. Identificador persistente de la
   partida en su base propia. Transacciones, recuperación tras reabrir,
   pruebas de borrado/reutilización de ranura y no duplicación.
3. Pantalla de logros con filtros individuales/globales, barras, cada
   peldaño desbloqueado y siguiente hito; siete idiomas. Logros de contexto
   (segunda ronda y Hall of Fame, lealtad, retiro a los 40, volver a
   franquicia de origen, remontar lesiones, etc.).
4. Galería de Leyendas de las carreras retiradas, récords y temporadas
   extraordinarias. Comparar por categorías y no solo por una puntuación.
5. Equipo personal durante carrera: recuperación, entrenamiento,
   representación y longevidad, con costes significativos y efectos
   moderados. No superar potencial oculto ni alterar dificultad de base.
6. Patrimonio común: ganancias históricas, disponible y gasto separados.
   Compras de legado para muchas carreras (precios iniciales orientativos:
   academia 3.000 M$, centro 5.000 M$, museo 8.000 M$, ciudad 15.000 M$).
   Calibrar según distribución observada de salarios; no dar ventajas
   dominantes ni completar todo en una sola carrera. Las rutas alternativas
   no deben convertir las carreras siguientes en superestrellas garantizadas.
7. Decisiones y eventos que enlazan años sin más ventanas de interrupción.
8. Calibración, migraciones, 7 idiomas, pruebas móviles y compilación web.

## Estado de esta rama

Base en `progreso_global_jugador.dart` y adaptador de lectura en
`progreso_global_jugador_repository.dart`. Incluye los escalones de
50.000–1.000.000 puntos, 10–250 anillos y 1.000–50.000 millones de
dólares entre carreras, entre otros. Cada escalón tiene una clave estable
y conserva su propia barra. El modelo puede serializarse y volver a
cargarse sin sumar dos veces el mismo personaje.

Esta primera entrega es solo dominio y pruebas; no se conecta aún al ciclo
de partida ni escribe en la base. La persistencia requiere coordinar el
esquema y los puntos de guardado con PR #13, #14 y #16; no se debe
improvisar una migración ni tocar la versión de caché hasta la integración
jugable. No se toca main.


## Segunda entrega (rama apilada)

Almacenamiento compartido SQLite, identidad estable por ranura, copia idempotente por personaje y protección contra fotos anteriores; pruebas con ficheros temporales. Reserva el esquema 37 para el registro: la fase Entrenador reserva el 36. **Integrar el 36 antes del 37 y reconciliar sus migraciones antes de fusionar.** Se usa el patrón de documento SQL de la rama del entrenador, sin modificar las tablas generadas. Pendiente conectar la sincronización al avance del juego y al borrado de ranuras, después de reconciliar #13/#14/#16; todavía no hay impacto en UI.


## Tercera entrega: conexión con el flujo de juego

Cada cierre de temporada (incluyendo tandas), retiro y relectura del hub sincroniza con la base compartida. El menú rescata las ranuras anteriores; borrar o sobrescribir archiva primero. El reinicio de una ranura elimina solo su identidad local, nunca su foto compartida. Al integrar el nuevo inicio Entrenador de #16, añadir `archivarJugadorDeRanura(db)` antes de importar/resetear una ranura; comprobar también conflictos de `start_menu_screen`, `slots_repository` y caché. Se reserva v23 provisionalmente y se incrementará sobre la versión final combinada. La pantalla de logros y galería sigue pendiente.


## Cuarta entrega: interfaz

Nueva pantalla de logros de jugador con pestañas globales, individuales y galería de retirados, accesible desde el menú y el hub. Los objetivos usan barras y peldaños visibles; textos en siete idiomas. Caché v24 provisional. Pendiente economía de legado y comprobación visual en móvil.


## Quinta entrega: base del patrimonio

Separación de ingresos históricos, liquidados al retiro, disponibles y gastados. Compra única y transaccional de academia (3.000 M$), centro (5.000 M$), museo (8.000 M$) y ciudad (15.000 M$). Los precios quedan pendientes de calibración con carreras reales. La migración 38 agrega solamente la tabla de compras. Sin ventajas deportivas automáticas. Pendiente interfaz de compra y equipamiento personal durante la carrera.


## Museo modular (acordado con el dueño)

Ocho salas comprables por separado: campeones, premios, Hall of Fame, récords, camisetas, internacional, temporadas e inmortalidad. Tres niveles por sala (1.000, 2.000 y 4.000 M$ adicionales): 8.000 M$ para inaugurar todo y 56.000 M$ para completar. El nivel 1 exhibe tres piezas, el 2 diez y el 3 toda la colección paginada. Compra previa del museo monolítico se conserva como ocho niveles iniciales. Se guardan los detalles auténticos de temporadas, equipos, anillos, copas, MVP, MVP de Finales, medallas y dorsal último en el JSON existente; no hay otra migración. Fotos antiguas sin detalle conservan sus totales; no se inventan piezas. Estatuas con Hall of Fame y 5 anillos, 3 MVP o 30.000 puntos (requisitos provisionales). Acceso desde Logros de jugador > Museo. Los logros del museo muestran apertura de salas, nivel completo, anillos y estatuas. La galería sigue siendo gratuita. Sin ventajas deportivas. Caché provisional v25; reconciliar al integrar.


## Hazañas y avisos

12 logros de contexto (robo del draft, lealtad, regreso, novato campeón, dinastía, triple corona, doblete, renacer, oro nacional, longevidad, triple doble, tres equipos campeones), con objetivos globales de 1, 5 y 10 personajes distintos. La lesión grave se conserva en las fotos de temporadas ya cerradas. Las fotos antiguas sin historia no inventan hazañas. Una sección expandible en los logros individuales/globales enseña condiciones, peldaños y barras. Los avisos agrupan los desbloqueos estadísticos y contextuales nuevos de cada tanda; se comparan las claves antes y después de guardar en una transacción compartida. Sin nueva migración; caché provisional v26.


## Equipo personal durante la carrera

Tres servicios opcionales por temporada: fisioterapia (3 M$, -15% riesgo base de lesión), preparación técnica y física (5 M$, +1 al efecto anual de media sin modificar el techo), representación (2 M$, +5% al valor de mercado de nuevos contratos, respetando los límites y sin tocar contratos firmados). Solo uno, se reserva con salarios ya cobrados y se puede cancelar antes de avanzar. Sin renovación automática: en una tanda beneficia únicamente a la primera temporada. El coste se devenga al cerrar ese año; al retirarse una reserva sin usar queda liberada. El patrimonio global recibe ingresos netos al retiro, pero las estadísticas y logros de ganancias siguen contando los salarios brutos. Los precios y efectos son iniciales, pendientes de calibración. Migración 39 aditiva para tabla local, posterior a 36/37/38; limpiar al reiniciar ranura después de archivarla. Caché provisional v27.


## Clasificación y comparación de leyendas

Galería ordenable por 14 categorías (totales, promedios, premios, longevidad, salarios y patrimonio neto), clasificación con empates y sin inventar medias si faltan partidos. Comparador de dos personajes retirados, ventaja por métrica, sin puntuación artificial de grandeza. Pruebas a 390 px. Calibración reproducible de seis carreras con semillas, distintas posiciones y mejores ofertas salariales (sin eventos ni especialistas); deja en los logs salarios mínimo, máximo y mediana. Se comprueba el límite teórico 26 temporadas de 70 M$ = 1.820 M$, menos que dos salas básicas de 1.000 M$. Aún no se cambian precios hasta medir el resultado. Caché provisional v28; no añade migración.


## Calibración final y preparación de publicación

Seis carreras simuladas con las mejores ofertas, sin eventos ni equipo personal: 112,3–318,1 M$ brutos; mediana 219,85 M$. Se conserva el precio de apertura (1.000 M$), y los niveles 2 y 3 pasan a 500 y 750 M$ adicionales: una sala completa cuesta 2.250 M$, todas las salas 18.000 M$. Las compras ya contabilizadas no se reescriben. El patrimonio sigue siendo neto al retiro.

Cuatro eventos de carrera dependientes del historial real (campeón, MVP, cambio de equipo, no clasificarse a playoffs), traducidos a siete idiomas, sin pantallas nuevas. Comparación de leyendas, calibración y eventos pasaron CI en #30 y #32.

Integración de los tres modos: migración 40 aditiva e idempotente para los cinco conjuntos de tablas; caché v33 provisional. Se mantiene el archivo del jugador antes de cambiar de modo en la misma ranura.

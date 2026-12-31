# Modo Entrenador y evolución de Franquicia

Decisiones del diseño con el dueño del juego, diciembre de 2026. El modo
usa la misma liga, calendario, motor de partidos, mercado y estética de
Franquicia. Se implementa por fases, sin romper partidas publicadas.

## Carrera profesional

- Nombre personalizado, sin edad obligatoria ni especialidad cerrada.
- Cuatro comienzos: carrera libre (cualquiera de las 30 franquicias),
  realista (los cuatro peores equipos por nivel de plantilla), retos
  (tres ofertas de reconstrucción con objetivos y plazos concretos) y
  entrenador de emergencia (avanza la liga hasta que se producen vacantes,
  con clasificación, lesiones y estadísticas reales de esa partida).
- Contratos, salario, prestigio, objetivos y confianza de la directiva.
  La directiva propone objetivos según plantilla y proyecto; el entrenador
  puede negociar ligeramente la exigencia. Un compromiso más ambicioso
  puede desbloquear algo de presupuesto dentro del sistema salarial actual.
- Cada verano se ofrecen normalmente entre dos y cuatro puestos, solo en
  clubes con motivos para sustituir al técnico. Puede haber menos ofertas.
  Puedes continuar en el equipo actual si te quieren mantener o cambiar
  libremente de equipo, aun con contrato, sin penalización ni negociación
  de salida. Los despidos durante la temporada deben ser muy raros, con
  avisos previos salvo casos extremos; entonces se permite cambiar de equipo.
  Si quedas sin trabajo, la carrera continúa hasta encontrar una vacante.
- Las dificultades salen del proyecto de cada club, sin niveles artificiales.
- No hay selecciones nacionales ni informes previos a los partidos.
- Simulación instantánea con las mismas opciones que Franquicia (día,
  semana, mes, fecha, etc.). La simulación se detiene ante decisiones
  importantes según preferencias configurables. Las decisiones menores se
  pueden delegar; la continuidad laboral siempre requiere una respuesta.

## Habilidades

Doce habilidades de nivel 0 a 5, en cuatro grupos:

| Grupo | Habilidades |
|---|---|
| Gestión | Labia con la directiva, liderazgo, preparación física |
| Desarrollo | Desarrollo juvenil, tiro y técnica individual, entrenamiento defensivo |
| Ataque | Tiro exterior, juego interior, juego colectivo |
| Táctica | Defensa exterior, defensa interior, control del ritmo |

Creación: tres puntos obligatorios en cada grupo y dos libres (14 total).
Cada nivel 1, 2 y 3 cuesta un punto; 4 y 5 cuestan dos. Al terminar el año
se ganan tres puntos, más uno si se cumple el objetivo y otro si se supera
claramente. Los puntos se acumulan; tras el comienzo se gastan libremente.
Completar todo requiere 84 puntos (14 temporadas excelentes desde el inicio).
Prestigio y capacidad son independientes. Los entrenadores de la CPU tienen
las mismas habilidades, progresan automáticamente y conservan sus perfiles
al cambiar de club. Su identidad nunca revela el nombre real correspondiente.

## Clubes, mercado y control

La filosofía histórica de cada franquicia favorece un estilo reconocible.
Puede evolucionar lentamente con años de éxito, sin obligar a jugar de una
forma que no encaje con la plantilla. Cada entrenador tiene una preferencia
táctica propia y una afinidad con el proyecto. El rendimiento debe seguir
dependiendo principalmente de los jugadores; calibrar efectos y salarios
antes de publicarlos. Las cifras de labia y liderazgo son ficticias, las
preferencias tácticas se inspiran en etapas históricas, no en una sola temporada.

En Franquicia eres presidente: contratas/despides al entrenador, decides
fichajes, traspasos, contratos, draft y finanzas. El técnico elige estilo,
quinteto, rotación, minutos, sexto hombre, estrellas y entrenamientos.
Puedes consultar sus decisiones y sugerir roles/minutos, sin imponerlos.
No hay despidos del presidente. El cambio de autoridad debe ser coherente
en pantallas y simulación y conservar las partidas guardadas.

En Entrenador decides alineaciones, táctica, minutos, roles y entrenamientos.
Desde el primer día puedes solicitar jugadores concretos, refuerzos por
posición o candidatos al director deportivo, sugerir bajas, traspasos,
renovaciones y draft, marcar imprescindibles. La influencia aumenta con
prestigio, labia, confianza, presupuesto y viabilidad; el club tiene la
última palabra y explica sus decisiones.

## Entrenamientos y bandeja de entrada

Plan general persistente (equilibrado, ataque, defensa, tiro, desarrollo
juvenil, recuperación) y hasta tres jugadores con trabajo individual. En
Franquicia los gestiona enteramente el entrenador contratado; en Entrenador
los elige quien juega. Mejoras graduales según habilidades y duración,
respetando potencial, envejecimiento y frecuencia actual de lesiones.

Bandeja de entrada con mensajes informativos, respuestas y decisiones.
Avisos antes del cierre de traspasos y agencia libre, antes del draft,
pretemporada, final de temporada, peticiones y ofertas. Eventos situacionales
como peleas, falta de minutos, crítica táctica, disciplina, problemas de
vestuario; preguntas de prensa ocasionales. Satisfacción del jugador y su
relación con el entrenador bastan, sin multitud de rasgos ocultos.
Las estrellas tienen más peso; pueden pedir el traspaso, negarse a renovar,
rendir menos o cuestionar al entrenador. Los conflictos graves son raros,
ligados a causas y con seguimiento, no preguntas repetidas sin motivo.

## Legado

Franquicia y Entrenador finalizan tras 25 temporadas (última 2050-51 si se
empieza en 2026-27), con consulta de la partida terminada. Retirada voluntaria
del entrenador al terminar una temporada. Resúmenes específicos del rol:
Franquicia (récords del club, títulos, temporadas, leyendas y draft) y
Entrenador (equipos dirigidos, títulos, prestigio, objetivos, habilidades,
premios, ganancias). En ambos: top cinco de partidos, puntos, asistencias y
rebotes durante la gestión del presidente o entrenador, acumulando etapas del
mismo jugador. Sin listas de robos, tapones, anillos por jugador o mejora de media.

Entrenador del Año: victorias, expectativas superadas y desarrollo del equipo.
Palmarés y récords históricos de entrenadores en ambos modos.
Tarjetas compartibles (carrera y retos), con los componentes y estética del
juego, logros destacados, estadísticas competitivas y enlace al juego.
Posibilidad de compartir durante la carrera además de al finalizar; aprovechar
el sistema común de tarjetas, incluida la mejora pendiente de Jugador.

## Entregas

1. Modelo de habilidades compartido, filosofía inicial, afinidad y perfiles
   visibles en el mercado. Integrar progresivamente la decisión táctica y
   autonomía del entrenador, con pruebas.
2. Alta, guardado y menú de Entrenador, cuatro modalidades de inicio.
3. Contratos, objetivos, prestigio, cambio de equipo y despidos.
4. Bandeja de entrada, vestuario y prensa, interrupciones configurables.
5. Peticiones de mercado y relación con dirección deportiva.
6. Planes de entrenamiento para ambos modos.
7. Premios, récords, fin de carrera, tarjetas de resumen y compartir.
8. Calibración: simulaciones a largo plazo, migraciones, siete idiomas,
   pantallas a 390 px, análisis, pruebas y compilación web.

Fuentes históricas consultadas: archivos oficiales de Boston (tradición de
juego colectivo), Detroit (defensa de los campeones), Lakers (Showtime),
Memphis (etapa Grit and Grind), Denver (ataque de los ochenta), Utah
(bloqueo y continuación), Sacramento (movimiento de balón de los 2000),
Golden State (ataque en movimiento), Oklahoma City (construcción vía draft)
y San Antonio (circulación de balón). Son inspiración para el juego, no
valoraciones personales comprobadas de los técnicos activos.

## Fase 2: creación y guardado

La identidad y la progresión del usuario viven en el documento SQLite
`entrenador_usuario`, añadido en la migración 36. La fila compartida de
`Entrenadores` conserva contrato, récord y las facetas del motor. El inicio
realista y los retos se recalculan por fuerza de plantilla, y Emergencia
avanza el calendario hasta que se abre un banquillo. La carrera en búsqueda
usa una franquicia como ancla técnica hasta firmar; el seguimiento laboral
y la atribución completa de logros se completan en las fases siguientes.
La interfaz de verano todavía comparte el flujo antiguo: no fusionar esta
fase por separado hasta completar los cambios de autoridad y de contratos.

## Ampliación estratégica (issue #17)

- Fase 3: objetivos, prestigio, confianza, ofertas en función del rendimiento
  y afinidad; avisos antes de un despido y objetivos con diferencia real entre
  lo conseguido y lo prometido.
- Fase 4: costes y oportunidades de las solicitudes de mercado, desarrollo
  frente a recuperación y minutos; la directiva conserva la última palabra.
- Fase 5: satisfacción y relación con el técnico ligadas a minutos, roles,
  resultados y relevancia del jugador; conflictos con avisos, causas y
  consecuencias proporcionadas, sin repetir eventos ni subir lesiones.
- Fase 6: complementariedad de la rotación y contrapesos tácticos moderados,
  basados en atributos reales del modelo y probados con simulaciones;
  información posterior al partido, sin informes previos ni ventajas rígidas.
- Fase 7: récords personales y del club, proyectos reconstruidos y objetivos,
  legado compartible con la estética actual y sin estadísticas descartadas.

Cada fase conserva la rapidez de simulación, el control que corresponde al
papel del usuario y las siete traducciones. No se toca el trabajo de Jugador;
se revisan los archivos compartidos al integrar.

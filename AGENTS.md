# American Basket Manager: normas para agentes

Manager de baloncesto en Flutter que se juega en la web. La app está en
`app/manager_nba` y el motor de partidos en `app/packages/sim_engine`.
«manager_nba» es el nombre interno del paquete: no lo renombres.

Quien lo lleva no es programador. Háblale en español, sin jerga, y dile qué
va a notar al jugar, qué has comprobado y qué no.

## Lo que no se puede romper

- **Partidas guardadas.** Hay gente con carreras en marcha. Los cambios de
  base de datos son solo aditivos: tabla o columna nueva, subir
  `schemaVersion` y añadir su `if (from < N)` en
  `lib/data/database/app_database.dart`. Nunca borrar ni renombrar. Después,
  `dart run build_runner build`.
- **Ningún nombre real en activo.** El repositorio es público. Jugadores y
  entrenadores en activo llevan nombre inventado y un código `J-xxxxxxxx` en
  vez del verdadero; no escribas la equivalencia en ningún sitio, tampoco en
  commits ni en pull requests. Las leyendas retiradas sí van con su nombre.
- **Nada de «NBA»** en lo que ve quien juega, ni logos o escudos reales.
- **7 idiomas.** Todo texto visible sale de `t(context)`: se declara en
  `lib/i18n/textos.dart` y se traduce en `textos_{es,en,fr,pt,de,it,zh}.dart`.

## Publicar

- **Todo lo que entra en `main` se publica solo** y le llega a la gente.
  Trabaja siempre en una rama y abre una pull request. No la fusiones: eso
  lo decide el dueño.
- Si cambia algo del juego, suma uno al número de `CACHE` en
  `app/manager_nba/web/sw.js`. Sin eso, quien ya lo tiene se queda con la
  versión vieja.
- Antes de empezar, parte de `main` al día y mira si hay otra pull request
  abierta: aquí trabaja más de un agente. No toques las ramas `claude/*`.

## Comprobar

Flutter 3.50.4, la misma versión que usa GitHub (en una máquina vacía,
`bash tool/preparar_codex.sh` lo instala todo). Desde `app/manager_nba`:

```bash
flutter pub get
dart analyze lib test
flutter test
flutter build web --release --no-web-resources-cdn --pwa-strategy=none
```

- La suite entera tarda varios minutos. Se puede repartir con
  `--total-shards 3 --shard-index 0` (y 1 y 2).
- Si tocas el motor, `dart test` en `app/packages/sim_engine`.
- No desactives ni aflojes una prueba para que pase.
- Una tirada de `Random` nueva desplaza las siguientes: una prueba con
  semilla fija puede caer sin que haya un fallo. Compruébalo antes de darlo
  por hecho.
- `pumpAndSettle()` no acaba si hay una ruedecita girando. Los ficheros
  grandes de `assets/data` se cargan en `setUp`, no dentro de `testWidgets`.

## Cómo se escribe aquí

- Código, comentarios y pruebas en español. Los comentarios cuentan el
  porqué, no el qué.
- Antes de crear algo, busca si ya existe: la lógica en `lib/domain`, los
  widgets y colores en `lib/shared` (`estilo.dart`). Modo Franquicia y Modo
  Jugador comparten casi todo.
- Se juega sobre todo en móvil: comprueba las pantallas a 390 px de ancho.
- En la web cada consulta a la base es un viaje a otro hilo. Agrupa lecturas
  y escrituras en una transacción o en un `batch`.

## Decisiones tomadas

- En Franquicia eres el presidente: no te pueden echar. Los despidos y los
  objetivos quedan para un futuro modo entrenador.
- La frecuencia de lesiones no se sube.

El historial y los motivos están en `docs/plan.md`,
`docs/plan_modo_carrera.md` y `docs/roadmap.md`. Son largos: busca en ellos,
no los leas enteros.

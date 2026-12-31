/// Las decisiones del Modo Carrera: antes de cada temporada pasa algo y
/// eliges qué hacer.
///
/// Dos reglas de diseño:
/// - Un evento solo sale cuando tiene sentido ([EventoDeCarrera.encaja]):
///   la universidad no se plantea a los 30, ni el declive a los 19.
/// - Elegir no garantiza nada. Cada opción tiene varios [Desenlace] con su
///   peso, y al jugador solo se le enseña una pista ([RiesgoOpcion]). Las
///   opciones arriesgadas rinden de media parecido a las seguras, pero con
///   mucha más dispersión: son para quien quiere jugársela, no la
///   respuesta correcta.
///
/// El catálogo original conserva sus textos españoles. Los eventos
/// contextuales tienen traducciones en la interfaz.
library;

import 'dart:math';

/// La pista que se enseña junto a cada opción.
enum RiesgoOpcion { segura, arriesgada, muyArriesgada }

/// Una de las cosas que pueden pasar al elegir una opción.
class Desenlace {
  /// Cuánto pesa frente a los demás desenlaces de su opción.
  final int peso;

  /// Lo que empuja tu media esta temporada (nunca por encima de tu techo).
  final int media;

  /// Lo que mueve tu techo, para siempre. Es raro y no se dice.
  final int techo;

  /// Probabilidad añadida de lesión seria esta temporada.
  final double lesion;

  final String mensaje;

  const Desenlace(
    this.peso,
    this.mensaje, {
    this.media = 0,
    this.techo = 0,
    this.lesion = 0,
  });
}

class OpcionDeEventoDeCarrera {
  final String texto;
  final RiesgoOpcion riesgo;
  final List<Desenlace> desenlaces;

  const OpcionDeEventoDeCarrera(this.texto, this.riesgo, this.desenlaces);

  Desenlace resolver(Random rng) {
    var dado = rng.nextInt(desenlaces.fold(0, (a, d) => a + d.peso));
    for (final d in desenlaces) {
      dado -= d.peso;
      if (dado < 0) return d;
    }
    return desenlaces.last;
  }
}

/// Situaciones verificables de la carrera, no suposiciones narrativas.
enum ContextoEventoJugador { campeon, cambioEquipo, mvp, sinPlayoffs }

/// Lo que hace falta saber de tu momento para elegir un evento.
class MomentoDeCarrera {
  final bool enLaNba;
  final int edad;
  final int media;

  /// ¿Vienes de una temporada con una lesión de las serias?
  final bool vieneDeLesion;
  final Set<ContextoEventoJugador> contextos;

  const MomentoDeCarrera({
    required this.enLaNba,
    required this.edad,
    required this.media,
    this.vieneDeLesion = false,
    this.contextos = const {},
  });
}

class EventoDeCarrera {
  /// Identificador estable: se guarda para no repetir evento enseguida.
  final String clave;
  final String titulo;
  final String descripcion;
  final List<OpcionDeEventoDeCarrera> opciones;

  /// null: puede salir tanto de juvenil como en la NBA.
  final bool? nba;
  final int edadMin;
  final int edadMax;
  final int mediaMin;
  final int mediaMax;
  final bool soloTrasLesion;
  final ContextoEventoJugador? contexto;

  const EventoDeCarrera({
    required this.clave,
    required this.titulo,
    required this.descripcion,
    required this.opciones,
    this.nba,
    this.edadMin = 0,
    this.edadMax = 99,
    this.mediaMin = 0,
    this.mediaMax = 99,
    this.soloTrasLesion = false,
    this.contexto,
  });

  bool encaja(MomentoDeCarrera m) =>
      (nba == null || nba == m.enLaNba) &&
      m.edad >= edadMin &&
      m.edad <= edadMax &&
      m.media >= mediaMin &&
      m.media <= mediaMax &&
      (!soloTrasLesion || m.vieneDeLesion) &&
      (contexto == null || m.contextos.contains(contexto));

  /// La que se toma sola en los años en los que no se pregunta (cadencia de
  /// 2 o 3): la más prudente.
  OpcionDeEventoDeCarrera get opcionPorDefecto => opciones.firstWhere(
      (o) => o.riesgo == RiesgoOpcion.segura,
      orElse: () => opciones.first);
}

const _segura = RiesgoOpcion.segura;
const _arriesgada = RiesgoOpcion.arriesgada;
const _muyArriesgada = RiesgoOpcion.muyArriesgada;

const catalogoDeEventosDeCarrera = <EventoDeCarrera>[
  // --- Contexto real de la última temporada ---
  EventoDeCarrera(
    clave: 'defender_corona',
    titulo: 'Defender la corona',
    descripcion: 'Acabas de ganar el campeonato. Todos esperan que vuelvas a hacerlo.',
    nba: true,
    contexto: ContextoEventoJugador.campeon,
    opciones: [
      OpcionDeEventoDeCarrera('Conservar la rutina', _segura, [
        Desenlace(1, 'Mantienes la estabilidad.'),
        Desenlace(1, 'La experiencia del título te da confianza.', media: 1),
      ]),
      OpcionDeEventoDeCarrera('Preparar una nueva versión de tu juego', _arriesgada, [
        Desenlace(3, 'Tu nuevo repertorio sorprende a los rivales.', media: 2),
        Desenlace(2, 'Pierdes automatismos que ya funcionaban.', media: -2),
      ]),
    ],
  ),
  EventoDeCarrera(
    clave: 'nuevo_vestuario',
    titulo: 'Un nuevo vestuario',
    descripcion: 'Has cambiado de equipo desde la temporada anterior. Toca ganarse un sitio.',
    nba: true,
    contexto: ContextoEventoJugador.cambioEquipo,
    opciones: [
      OpcionDeEventoDeCarrera('Escuchar a los compañeros', _segura, [
        Desenlace(1, 'Te adaptas poco a poco.'),
        Desenlace(1, 'La química del equipo crece.', media: 1),
      ]),
      OpcionDeEventoDeCarrera('Imponer tu estilo desde el primer día', _arriesgada, [
        Desenlace(3, 'Tu iniciativa acelera la adaptación.', media: 2),
        Desenlace(2, 'Cuesta encontrar tu sitio en el nuevo sistema.', media: -2),
      ]),
    ],
  ),
  EventoDeCarrera(
    clave: 'peso_mvp',
    titulo: 'El peso del MVP',
    descripcion: 'La pasada temporada te eligieron MVP. Ahora te estudian más que nunca.',
    nba: true,
    contexto: ContextoEventoJugador.mvp,
    opciones: [
      OpcionDeEventoDeCarrera('Pulir tus fundamentos', _segura, [
        Desenlace(1, 'Mantienes tu nivel.'),
        Desenlace(1, 'Los detalles marcan la diferencia.', media: 1),
      ]),
      OpcionDeEventoDeCarrera('Desarrollar recursos inesperados', _arriesgada, [
        Desenlace(3, 'Tienes nuevas respuestas ante las defensas.', media: 2),
        Desenlace(2, 'El cambio te resta eficacia.', media: -2),
      ]),
    ],
  ),
  EventoDeCarrera(
    clave: 'primavera_corta',
    titulo: 'Una primavera demasiado corta',
    descripcion: 'La temporada anterior acabó sin clasificarse para playoffs. Quieres que esta sea diferente.',
    nba: true,
    contexto: ContextoEventoJugador.sinPlayoffs,
    opciones: [
      OpcionDeEventoDeCarrera('Revisar tus puntos débiles', _segura, [
        Desenlace(1, 'Identificas qué mejorar.'),
        Desenlace(1, 'El trabajo paciente da resultado.', media: 1),
      ]),
      OpcionDeEventoDeCarrera('Cambiar por completo tu preparación', _arriesgada, [
        Desenlace(3, 'La nueva preparación te devuelve el impulso.', media: 2),
        Desenlace(2, 'La nueva rutina te hace perder el ritmo.', media: -2),
      ]),
    ],
  ),

  // --- Solo de juvenil ------------------------------------------------------
  EventoDeCarrera(
    clave: 'estiron',
    titulo: 'El estirón',
    descripcion:
        'Has crecido varios centímetros en pocos meses y el cuerpo no te responde como antes.',
    nba: false,
    opciones: [
      OpcionDeEventoDeCarrera('Darle tiempo al cuerpo', _segura, [
        Desenlace(3, 'Vas cogiendo el sitio a tu nuevo cuerpo, sin prisa.'),
        Desenlace(1, 'En cuanto te acostumbras, juegas con otra altura.',
            media: 1),
      ]),
      OpcionDeEventoDeCarrera('Cambiar de estilo de juego', _arriesgada, [
        Desenlace(2, 'El nuevo estilo te queda como un guante.',
            media: 2, techo: 1),
        Desenlace(3, 'Pierdes lo que sabías hacer y no ganas nada nuevo.',
            media: -2),
      ]),
    ],
  ),
  EventoDeCarrera(
    clave: 'subir_categoria',
    titulo: 'Te suben de categoría',
    descripcion:
        'El entrenador quiere que juegues con gente dos años mayor que tú.',
    nba: false,
    opciones: [
      OpcionDeEventoDeCarrera('Quedarte con los de tu edad', _segura, [
        Desenlace(2, 'Mandas en tu categoría y ganas confianza.', media: 1),
        Desenlace(1, 'Te sobra nivel y te acabas aburriendo.'),
      ]),
      OpcionDeEventoDeCarrera('Dar el salto', _arriesgada, [
        Desenlace(3, 'Los golpes te hacen mejor. Aprendes a toda velocidad.',
            media: 3),
        Desenlace(2, 'Casi no juegas y pierdes medio año.', media: -2),
      ]),
    ],
  ),
  EventoDeCarrera(
    clave: 'estudios',
    titulo: 'Los estudios',
    descripcion:
        'Se acumulan los exámenes y los entrenamientos. No llegas a todo.',
    nba: false,
    opciones: [
      OpcionDeEventoDeCarrera('Repartir el tiempo', _segura, [
        Desenlace(1, 'Apruebas todo y no pierdes el ritmo.'),
        Desenlace(1, 'La disciplina también se nota en la pista.', media: 1),
      ]),
      OpcionDeEventoDeCarrera('Todo al baloncesto', _arriesgada, [
        Desenlace(3, 'Horas y horas de gimnasio. Se nota.', media: 2),
        Desenlace(2, 'Suspendes y el club te aparta varias semanas.',
            media: -2),
      ]),
    ],
  ),
  EventoDeCarrera(
    clave: 'agente',
    titulo: 'Un agente en la grada',
    descripcion:
        'Un representante con fama de tiburón promete ponerte en el escaparate.',
    nba: false,
    edadMin: 17,
    opciones: [
      OpcionDeEventoDeCarrera('Seguir con tu familia', _segura, [
        Desenlace(1, 'Sin ruido alrededor, solo juegas.'),
        Desenlace(1, 'La calma te sienta bien.', media: 1),
      ]),
      OpcionDeEventoDeCarrera('Firmar con él', _arriesgada, [
        Desenlace(1, 'Te mete en los mejores campus del verano.', media: 3),
        Desenlace(1, 'Mucho evento, mucha foto y poco entrenamiento.',
            media: -2),
      ]),
    ],
  ),
  EventoDeCarrera(
    clave: 'campus',
    titulo: 'Campus de élite',
    descripcion:
        'Te invitan al campus donde van los mejores de tu generación, delante de cien ojeadores.',
    nba: false,
    edadMin: 17,
    opciones: [
      OpcionDeEventoDeCarrera('Ir a aprender', _segura, [
        Desenlace(2, 'Vuelves con dos o tres trucos nuevos.', media: 1),
        Desenlace(1, 'Una buena experiencia, sin más.'),
      ]),
      OpcionDeEventoDeCarrera('Ir a comértelos a todos', _muyArriesgada, [
        Desenlace(2, 'Eres el nombre del que habla todo el mundo.',
            media: 3, techo: 1),
        Desenlace(3, 'Te pasas de revoluciones y te ponen en tu sitio.',
            media: -2),
        Desenlace(1, 'Fuerzas tanto que sales cojeando.',
            media: -1, lesion: 0.2),
      ]),
    ],
  ),

  // --- Para cualquier edad --------------------------------------------------
  EventoDeCarrera(
    clave: 'pretemporada',
    titulo: 'Plan de pretemporada',
    descripcion:
        'Tu entrenador te propone un plan de trabajo extra antes de que arranque el curso.',
    opciones: [
      OpcionDeEventoDeCarrera('Un plan equilibrado', _segura, [
        Desenlace(1, 'Progresas sin arriesgar de más.', media: 1),
        Desenlace(1, 'Llegas fresco, sin ventaja extra.'),
      ]),
      OpcionDeEventoDeCarrera('A tope, sin descanso', _arriesgada, [
        Desenlace(3, 'Llegas hecho un toro.', media: 2),
        Desenlace(1, 'Llegas fundido a la primera jornada.', media: -1),
        Desenlace(1, 'El cuerpo empieza a avisar.', lesion: 0.15),
      ]),
    ],
  ),
  EventoDeCarrera(
    clave: 'mecanica_tiro',
    titulo: 'Cambiar la mecánica de tiro',
    descripcion:
        'Un especialista asegura que tu tiro tiene un defecto y que corregirlo te cambiaría la carrera.',
    edadMax: 29,
    opciones: [
      OpcionDeEventoDeCarrera('Retocar solo un detalle', _segura, [
        Desenlace(1, 'Un ajuste pequeño que suma.', media: 1),
        Desenlace(1, 'Todo sigue más o menos igual.'),
      ]),
      OpcionDeEventoDeCarrera('Reconstruirla desde cero', _muyArriesgada, [
        Desenlace(2, 'Meses horribles… y de repente entra todo.',
            media: 3, techo: 2),
        Desenlace(3, 'Ni el tiro viejo ni el nuevo. Has perdido la confianza.',
            media: -3),
      ]),
    ],
  ),
  EventoDeCarrera(
    clave: 'video',
    titulo: 'Estudiar vídeo',
    descripcion:
        'El cuerpo técnico te ofrece sesiones de vídeo de los rivales antes de cada partido.',
    opciones: [
      OpcionDeEventoDeCarrera('Verlo con detalle', _segura, [
        Desenlace(2, 'Empiezas a ver las jugadas antes de que pasen.',
            media: 1),
        Desenlace(1, 'Interesante, pero no cambia nada.'),
      ]),
      OpcionDeEventoDeCarrera('Jugar por instinto', _arriesgada, [
        Desenlace(1, 'Juegas suelto, sin pensar. Te sale todo.', media: 2),
        Desenlace(1, 'Los rivales sí te han estudiado a ti.', media: -1),
      ]),
    ],
  ),
  EventoDeCarrera(
    clave: 'rodilla',
    titulo: 'Molestia en la rodilla',
    descripcion:
        'Notas un pinchazo al frenar. El fisio te da a elegir cómo llevarlo.',
    opciones: [
      OpcionDeEventoDeCarrera('Parar y curarte bien', _segura, [
        Desenlace(1, 'Pierdes ritmo, pero la rodilla responde.', media: -1),
        Desenlace(2, 'Vuelves como nuevo.'),
      ]),
      OpcionDeEventoDeCarrera('Jugar con dolor', _muyArriesgada, [
        Desenlace(3, 'Aguantas y encima creces: ya no te asusta nada.',
            media: 2, lesion: 0.1),
        Desenlace(2, 'La rodilla dice basta.', media: -1, lesion: 0.5),
      ]),
    ],
  ),
  EventoDeCarrera(
    clave: 'verano',
    titulo: 'Meses libres por delante',
    descripcion: 'Se acabó el curso. ¿Qué haces con el verano?',
    opciones: [
      OpcionDeEventoDeCarrera('Descanso y algo de trabajo', _segura, [
        Desenlace(1, 'El equilibrio justo.', media: 1),
        Desenlace(1, 'Vuelves descansado y poco más.'),
      ]),
      OpcionDeEventoDeCarrera('Entrenar todos los días', _arriesgada, [
        Desenlace(3, 'Llegas a la pretemporada como un tren.', media: 2),
        Desenlace(2, 'Llegas quemado antes de empezar.', media: -1),
      ]),
      OpcionDeEventoDeCarrera('Desconectar del todo', _arriesgada, [
        Desenlace(1, 'Vuelves con unas ganas de jugar que no recordabas.',
            media: 1),
        Desenlace(1, 'Vuelves con cinco kilos de más.', media: -2),
      ]),
    ],
  ),
  EventoDeCarrera(
    clave: 'musculo',
    titulo: 'Más músculo',
    descripcion:
        'El preparador físico cree que con ocho kilos más serías otro jugador.',
    edadMax: 28,
    opciones: [
      OpcionDeEventoDeCarrera('Ganar fuerza poco a poco', _segura, [
        Desenlace(1, 'Aguantas mejor los choques.', media: 1),
        Desenlace(1, 'Apenas se nota, pero no molesta.'),
      ]),
      OpcionDeEventoDeCarrera('Los ocho kilos, ya', _arriesgada, [
        Desenlace(2, 'Nadie te mueve. Eres otro jugador.', media: 2, techo: 1),
        Desenlace(2, 'Has perdido la chispa en el primer paso.', media: -2),
        Desenlace(1, 'Las articulaciones protestan.', lesion: 0.2),
      ]),
    ],
  ),
  EventoDeCarrera(
    clave: 'psicologo',
    titulo: 'La cabeza',
    descripcion:
        'Llevas semanas dándole vueltas a cada fallo. Te ofrecen un psicólogo deportivo.',
    opciones: [
      OpcionDeEventoDeCarrera('Aceptar la ayuda', _segura, [
        Desenlace(2, 'Los fallos ya no te persiguen.', media: 1),
        Desenlace(1, 'Te ayuda a dormir mejor, que no es poco.'),
      ]),
      OpcionDeEventoDeCarrera('Resolverlo tú solo', _arriesgada, [
        Desenlace(1, 'Sales más duro de lo que entraste.', media: 2),
        Desenlace(1, 'La bola se hace más grande.', media: -2),
      ]),
    ],
  ),
  EventoDeCarrera(
    clave: 'guru',
    titulo: 'El gurú de internet',
    descripcion:
        'Un entrenador con millones de seguidores quiere prepararte con su método, que nadie ha visto en una pista seria.',
    opciones: [
      OpcionDeEventoDeCarrera('Pasar de él', _segura, [
        Desenlace(1, 'Sigues con los de siempre.'),
        Desenlace(1, 'Tu entrenador agradece la confianza y se vuelca.',
            media: 1),
      ]),
      OpcionDeEventoDeCarrera('Probar su método', _muyArriesgada, [
        Desenlace(1, 'Contra todo pronóstico, el tipo es un genio.',
            media: 3, techo: 2),
        Desenlace(2, 'Mucho vídeo a cámara lenta y cero resultados.',
            media: -2),
        Desenlace(1, 'Sus ejercicios te destrozan la espalda.',
            media: -1, lesion: 0.35),
      ]),
    ],
  ),

  // --- Primeros años en la NBA ----------------------------------------------
  EventoDeCarrera(
    clave: 'g_league',
    titulo: 'Te ofrecen la G League',
    descripcion:
        'No entras en la rotación. El club te propone bajar al filial para tener minutos de verdad.',
    nba: true,
    edadMax: 24,
    mediaMax: 76,
    opciones: [
      OpcionDeEventoDeCarrera('Aceptar y jugar', _segura, [
        Desenlace(2, 'Los minutos se notan.', media: 1),
        Desenlace(1, 'Juegas mucho, aprendes poco.'),
      ]),
      OpcionDeEventoDeCarrera('Pelear por tu sitio arriba', _arriesgada, [
        Desenlace(2, 'Una noche te dan minutos y ya no los sueltas.',
            media: 3),
        Desenlace(3, 'Un año entero viendo partidos desde el banquillo.',
            media: -1),
      ]),
    ],
  ),
  EventoDeCarrera(
    clave: 'veterano_mentor',
    titulo: 'El veterano del vestuario',
    descripcion:
        'Una vieja estrella de tu equipo se ofrece a trabajar contigo, pero a su manera.',
    nba: true,
    edadMax: 24,
    opciones: [
      OpcionDeEventoDeCarrera('Escuchar y tomar notas', _segura, [
        Desenlace(2, 'Te ahorra dos años de errores.', media: 1),
        Desenlace(1, 'Buenas historias, pocos ejercicios.'),
      ]),
      OpcionDeEventoDeCarrera('Uno contra uno cada noche', _arriesgada, [
        Desenlace(1, 'Te enseña lo que no enseña a nadie.', media: 2, techo: 1),
        Desenlace(2, 'Te gana siempre y te mina la moral.', media: -1),
        Desenlace(1, 'Un codo, una caída…', lesion: 0.2),
      ]),
    ],
  ),
  EventoDeCarrera(
    clave: 'novato_fiesta',
    titulo: 'La gran ciudad',
    descripcion:
        'Tienes dinero, veinte años y una ciudad entera que quiere invitarte a algo.',
    nba: true,
    edadMax: 23,
    opciones: [
      OpcionDeEventoDeCarrera('A casa pronto', _segura, [
        Desenlace(1, 'Aburrido, pero duermes ocho horas.', media: 1),
        Desenlace(1, 'Nadie habla de ti, para bien o para mal.'),
      ]),
      OpcionDeEventoDeCarrera('Vivir el momento', _arriesgada, [
        Desenlace(1, 'Eres feliz, y se nota cuando juegas.', media: 2),
        Desenlace(2, 'Llegas tarde a tres entrenamientos seguidos.',
            media: -2),
      ]),
    ],
  ),
  EventoDeCarrera(
    clave: 'muro_rookie',
    titulo: 'El muro',
    descripcion:
        'Nunca habías jugado 82 partidos. A mitad de curso las piernas pesan el doble.',
    nba: true,
    edadMax: 21,
    opciones: [
      OpcionDeEventoDeCarrera('Pedir menos minutos', _segura, [
        Desenlace(2, 'Llegas entero al final.'),
        Desenlace(1, 'Dosificarte te hace más listo.', media: 1),
      ]),
      OpcionDeEventoDeCarrera('Apretar los dientes', _arriesgada, [
        Desenlace(2, 'Rompes el muro y sales más fuerte.', media: 2),
        Desenlace(2, 'Te arrastras los dos últimos meses.', media: -1),
        Desenlace(1, 'El cansancio llama a las lesiones.', lesion: 0.25),
      ]),
    ],
  ),

  // --- NBA, según tu nivel --------------------------------------------------
  EventoDeCarrera(
    clave: 'companero_lesionado',
    titulo: 'Se lesiona el titular',
    descripcion:
        'El titular de tu puesto se pierde media temporada y todos te miran a ti.',
    nba: true,
    mediaMax: 84,
    opciones: [
      OpcionDeEventoDeCarrera('Hacer tu trabajo, sin más', _segura, [
        Desenlace(1, 'Cumples, y el entrenador toma nota.', media: 1),
        Desenlace(1, 'Nadie te lo reprocha, nadie lo recuerda.'),
      ]),
      OpcionDeEventoDeCarrera('Reclamar el equipo', _arriesgada, [
        Desenlace(2, 'Es tu momento, y lo aprovechas.', media: 3),
        Desenlace(2, 'Demasiado, demasiado pronto.', media: -2),
      ]),
    ],
  ),
  EventoDeCarrera(
    clave: 'sexto_hombre',
    titulo: 'Salir desde el banquillo',
    descripcion:
        'El entrenador cree que ayudarías más como sexto hombre que como titular.',
    nba: true,
    mediaMin: 72,
    mediaMax: 85,
    opciones: [
      OpcionDeEventoDeCarrera('Aceptar el papel', _segura, [
        Desenlace(1, 'Contra los suplentes te lo pasas en grande.', media: 1),
        Desenlace(1, 'Te adaptas sin hacer ruido.'),
      ]),
      OpcionDeEventoDeCarrera('Exigir la titularidad', _arriesgada, [
        Desenlace(1, 'Tenías razón, y se lo demuestras.', media: 2),
        Desenlace(1, 'Pierdes la titularidad y la confianza del técnico.',
            media: -2),
      ]),
    ],
  ),
  EventoDeCarrera(
    clave: 'especialista',
    titulo: 'Encontrar tu sitio',
    descripcion:
        'Los técnicos creen que podrías ganarte la vida muchos años haciendo muy bien una sola cosa.',
    nba: true,
    edadMin: 22,
    edadMax: 29,
    mediaMax: 79,
    opciones: [
      OpcionDeEventoDeCarrera('Ser un especialista', _segura, [
        Desenlace(3, 'Pocas cosas, pero todas bien.', media: 1),
        Desenlace(1, 'Tu papel queda claro. Tu margen, también.'),
      ]),
      OpcionDeEventoDeCarrera('Querer ser estrella', _muyArriesgada, [
        Desenlace(1, 'Todos se equivocaban contigo.', media: 3, techo: 3),
        Desenlace(3, 'Muchos tiros, pocos aciertos y silbidos.', media: -2),
      ]),
    ],
  ),
  EventoDeCarrera(
    clave: 'rival_estrella',
    titulo: 'Tu rival te menosprecia',
    descripcion:
        'Una estrella de la liga dice en público que estás sobrevalorado.',
    nba: true,
    mediaMin: 80,
    opciones: [
      OpcionDeEventoDeCarrera('No contestar', _segura, [
        Desenlace(1, 'La mejor respuesta, un buen año.', media: 1),
        Desenlace(1, 'Se olvida en una semana.'),
      ]),
      OpcionDeEventoDeCarrera('Contestar en la pista', _arriesgada, [
        Desenlace(1, 'Le metes cuarenta en su casa.', media: 2),
        Desenlace(1, 'Entras al trapo y pierdes la cabeza.', media: -1),
      ]),
    ],
  ),
  EventoDeCarrera(
    clave: 'lider',
    titulo: 'El vestuario se rompe',
    descripcion:
        'Dos compañeros no se hablan y todos esperan que tú hagas algo.',
    nba: true,
    edadMin: 24,
    mediaMin: 80,
    opciones: [
      OpcionDeEventoDeCarrera('Dejarlo en manos del técnico', _segura, [
        Desenlace(2, 'Se arregla solo, más o menos.'),
        Desenlace(1, 'Te centras en lo tuyo y juegas mejor.', media: 1),
      ]),
      OpcionDeEventoDeCarrera('Reunir al equipo', _arriesgada, [
        Desenlace(3, 'Desde ese día el equipo es tuyo.', media: 2),
        Desenlace(2, 'Ahora tampoco te hablan a ti.', media: -2),
      ]),
    ],
  ),
  EventoDeCarrera(
    clave: 'publicidad',
    titulo: 'Oferta publicitaria',
    descripcion:
        'Una marca de zapatillas te quiere en todos los carteles. Se llevaría medio verano.',
    nba: true,
    mediaMin: 78,
    opciones: [
      OpcionDeEventoDeCarrera('Rechazarla: toca entrenar', _segura, [
        Desenlace(1, 'Un verano serio.', media: 1),
        Desenlace(1, 'La marca ficha a otro. Tú, a lo tuyo.'),
      ]),
      OpcionDeEventoDeCarrera('Firmar', _arriesgada, [
        Desenlace(1, 'Verte en cada esquina te da una confianza brutal.',
            media: 2),
        Desenlace(2, 'Muchas fotos y pocas horas de pista.', media: -1),
      ]),
    ],
  ),
  EventoDeCarrera(
    clave: 'mas_balon',
    titulo: 'Las llaves del ataque',
    descripcion:
        'El entrenador te ofrece que todo el ataque pase por tus manos.',
    nba: true,
    edadMin: 21,
    edadMax: 31,
    mediaMin: 79,
    opciones: [
      OpcionDeEventoDeCarrera('Compartir la responsabilidad', _segura, [
        Desenlace(1, 'El equipo fluye y tú con él.', media: 1),
        Desenlace(1, 'Un año sólido.'),
      ]),
      OpcionDeEventoDeCarrera('Coger las llaves', _arriesgada, [
        Desenlace(2, 'Ves pases que nadie ve.', media: 2, techo: 1),
        Desenlace(2, 'Dobles marcas, pérdidas y críticas.', media: -2),
      ]),
    ],
  ),
  EventoDeCarrera(
    clave: 'pelicula',
    titulo: 'Hollywood llama',
    descripcion:
        'Quieren que hagas de ti mismo en una película que se rueda en agosto.',
    nba: true,
    mediaMin: 86,
    opciones: [
      OpcionDeEventoDeCarrera('Otro año será', _segura, [
        Desenlace(1, 'Nadie se acordará de la película. De tu temporada, sí.',
            media: 1),
        Desenlace(1, 'La película es un éxito sin ti. Vaya.'),
      ]),
      OpcionDeEventoDeCarrera('Luces, cámara…', _arriesgada, [
        Desenlace(1, 'Entrenas entre toma y toma y llegas volando.', media: 2),
        Desenlace(2, 'Llegas a la pretemporada sin haber tocado un balón.',
            media: -2),
      ]),
    ],
  ),

  // --- Tras una lesión ------------------------------------------------------
  EventoDeCarrera(
    clave: 'vuelta_lesion',
    titulo: 'La vuelta',
    descripcion:
        'Los médicos te dan el alta, con dudas. Tú sabes que no estás al cien por cien.',
    soloTrasLesion: true,
    opciones: [
      OpcionDeEventoDeCarrera('Esperar un mes más', _segura, [
        Desenlace(2, 'Vuelves tarde, pero vuelves bien.', media: 1),
        Desenlace(1, 'Cuesta coger el ritmo.'),
      ]),
      OpcionDeEventoDeCarrera('Volver ya', _muyArriesgada, [
        Desenlace(2, 'Como si nunca te hubieras ido.', media: 3),
        Desenlace(2, 'Recaída.', media: -1, lesion: 0.6),
      ]),
    ],
  ),
  EventoDeCarrera(
    clave: 'operacion',
    titulo: '¿Pasar por el quirófano?',
    descripcion:
        'Un cirujano cree que puede dejarte mejor que antes. Otro dice que ni se te ocurra.',
    soloTrasLesion: true,
    opciones: [
      OpcionDeEventoDeCarrera('Tratamiento conservador', _segura, [
        Desenlace(1, 'Lento, pero funciona.', media: 1),
        Desenlace(1, 'Te apañas.'),
      ]),
      OpcionDeEventoDeCarrera('Operarte', _muyArriesgada, [
        Desenlace(2, 'Un éxito. Hacía años que no saltabas así.',
            media: 2, techo: 2),
        Desenlace(2, 'Nunca vuelves a ser del todo el mismo.',
            media: -2, techo: -2),
      ]),
    ],
  ),

  // --- Veteranos ------------------------------------------------------------
  EventoDeCarrera(
    clave: 'reinventarse',
    titulo: 'Las piernas ya no son las de antes',
    descripcion:
        'Los jóvenes te pasan por al lado. O cambias tu juego o cambias de vida.',
    nba: true,
    edadMin: 31,
    opciones: [
      OpcionDeEventoDeCarrera('Jugar con la cabeza', _segura, [
        Desenlace(2, 'Llegas antes porque sales antes.', media: 1),
        Desenlace(1, 'La experiencia tapa algún agujero.'),
      ]),
      OpcionDeEventoDeCarrera('Entrenar como a los veinte', _arriesgada, [
        Desenlace(2, 'Has parado el reloj, al menos este año.', media: 3),
        Desenlace(1, 'El cuerpo ya no perdona.', media: -1, lesion: 0.3),
      ]),
    ],
  ),
  EventoDeCarrera(
    clave: 'descansar_partidos',
    titulo: 'Gestión de cargas',
    descripcion:
        'El cuerpo médico quiere que te saltes los partidos de días seguidos.',
    nba: true,
    edadMin: 30,
    opciones: [
      OpcionDeEventoDeCarrera('Hacerles caso', _segura, [
        Desenlace(1, 'Llegas entero a la primavera.', media: 1),
        Desenlace(1, 'Descansas, pero te falta ritmo.'),
      ]),
      OpcionDeEventoDeCarrera('Jugarlo todo', _arriesgada, [
        Desenlace(2, 'La gente ha pagado por verte, y se nota que lo sabes.',
            media: 2),
        Desenlace(2, 'Demasiados kilómetros.', media: -1, lesion: 0.2),
      ]),
    ],
  ),
  EventoDeCarrera(
    clave: 'mentor_tu',
    titulo: 'Ahora el veterano eres tú',
    descripcion:
        'El club ha elegido en el draft a un chaval de tu puesto y te pide que le enseñes.',
    nba: true,
    edadMin: 31,
    opciones: [
      OpcionDeEventoDeCarrera('Enseñarle todo', _segura, [
        Desenlace(1, 'Explicarlo te recuerda por qué te gusta esto.',
            media: 1),
        Desenlace(1, 'Aprende rápido. Quizá demasiado.'),
      ]),
      OpcionDeEventoDeCarrera('Defender tu sitio', _arriesgada, [
        Desenlace(1, 'Le sientas en el banquillo un año más.', media: 2),
        Desenlace(1, 'La directiva toma nota, y no para bien.', media: -1),
      ]),
    ],
  ),
  EventoDeCarrera(
    clave: 'clinica',
    titulo: 'Una clínica en Suiza',
    descripcion:
        'Dicen que allí les devuelven cinco años a las rodillas. Dicen.',
    nba: true,
    edadMin: 32,
    opciones: [
      OpcionDeEventoDeCarrera('Hielo y fisio, como siempre', _segura, [
        Desenlace(1, 'Lo que funciona no se toca.', media: 1),
        Desenlace(1, 'Un año más, una bolsa de hielo más.'),
      ]),
      OpcionDeEventoDeCarrera('Coger el avión', _muyArriesgada, [
        Desenlace(1, 'No sabes qué te han hecho, pero vuelas.', media: 4),
        Desenlace(2, 'Una estafa carísima.', media: -1),
        Desenlace(1, 'Algo ha ido mal.', media: -2, lesion: 0.4),
      ]),
    ],
  ),
];

/// Un evento que encaje con [momento], evitando los de [recientes] mientras
/// quede alguno más.
EventoDeCarrera elegirEventoDeCarrera(
  Random rng,
  MomentoDeCarrera momento, {
  Iterable<String> recientes = const [],
}) {
  final posibles =
      catalogoDeEventosDeCarrera.where((e) => e.encaja(momento)).toList();
  final nuevos =
      posibles.where((e) => !recientes.contains(e.clave)).toList();
  final donde = nuevos.isEmpty ? posibles : nuevos;
  // Recién salido de una lesión, lo normal es que el tema sea la lesión.
  final deLesion = donde.where((e) => e.soloTrasLesion).toList();
  if (deLesion.isNotEmpty && rng.nextDouble() < 0.7) {
    return deLesion[rng.nextInt(deLesion.length)];
  }
  final contextuales = donde.where((e) => e.contexto != null).toList();
  if (contextuales.isNotEmpty && rng.nextDouble() < 0.65) {
    return contextuales[rng.nextInt(contextuales.length)];
  }
  return donde[rng.nextInt(donde.length)];
}

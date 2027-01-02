import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../logros/aviso_de_logros.dart';
import '../../data/database/app_database.dart';
import '../../domain/anuncios.dart';
import '../../domain/draft_repository.dart';
import '../../domain/nueva_temporada_repository.dart';
import '../../domain/entrenadores_repository.dart';
import '../../domain/entrenador_usuario_repository.dart';
import '../../domain/tutorial_repository.dart';
import '../../domain/verano_repository.dart';
import '../../i18n/textos.dart';
import '../../shared/estilo.dart';
import '../mercado/agencia_libre_screen.dart';
import '../modo_entrenador/ofertas_laborales_entrenador_screen.dart';
import '../mercado/entrenador_screen.dart';
import '../mercado/renovaciones_screen.dart';
import '../tutorial/consejo_tutorial.dart';
import 'camisetas_nuevas_screen.dart';
import 'draft_screen.dart';
import 'hall_fama_screen.dart';
import 'patrocinadores_screen.dart';
import 'pretemporada_screen.dart';
import 'retirados_screen.dart';
import 'tarjeta_temporada_screen.dart';
import 'legado_gestion_screen.dart';
import '../../domain/legado_gestion_repository.dart';

/// Cierra el año y arranca el siguiente: envejecimiento, retiradas, Hall of
/// Fame, patrocinadores, renovaciones, draft, agencia libre y resumen de
/// pretemporada, cada paso en su pantalla y en ese orden.
///
/// Vive aquí y no dentro del Calendario porque se puede lanzar desde dos
/// sitios: el panel de playoffs del calendario y el bracket, que es donde
/// estás cuando ganas el anillo y quieres seguir tirando de hilo sin volver
/// atrás.
///
/// Cada paso queda apuntado en la base (ver verano_repository.dart): si la
/// app se cierra a medias, se sigue por donde ibas en vez de cerrar el año
/// otra vez. Por eso mismo sirve igual para empezarlo que para retomarlo.
///
/// Devuelve true si el cambio se completó. False es que se ha interrumpido:
/// sigue pendiente, y el menú principal lo retoma.
Future<bool> ejecutarCambioDeTemporada(
  BuildContext context,
  AppDatabase db,
  String equipoUsuario,
) =>
    _enMarcha[db] ??= _conTelonDeFondo(context, db, equipoUsuario)
        .whenComplete(() => _enMarcha[db] = null);

/// Al terminar la última Final, abre el legado sin iniciar otro verano.
/// También se puede volver al legado con el botón de resumen final.
Future<void> mostrarLegadoSiFinDeCarrera(
  BuildContext context,
  AppDatabase db,
  String equipoUsuario,
) async {
  final temporada = await leerTemporada(db);
  if (temporada.numero < limiteTemporadasGestion || !context.mounted) return;
  await Navigator.of(context).push<void>(MaterialPageRoute(
    builder: (context) => LegadoGestionScreen(db: db, equipo: equipoUsuario),
  ));
}

/// El cambio que se está haciendo ahora mismo en cada partida, para que no
/// haya nunca dos a la vez.
final _enMarcha = Expando<Future<bool>>();

/// Retoma el cambio de temporada que se quedara a medias. Devuelve false si
/// no había ninguno.
Future<bool> retomarCambioDeTemporada(
  BuildContext context,
  AppDatabase db,
  String equipoUsuario,
) async {
  // Al saltar al menú desde una pantalla del verano, aquel recorrido está
  // terminando de deshacerse: primero que acabe.
  final anterior = _enMarcha[db];
  if (anterior != null) await anterior;
  if (await leerVeranoPendiente(db) == null || !context.mounted) return false;
  if (ModalRoute.of(context)?.isCurrent == false) return false;
  return ejecutarCambioDeTemporada(context, db, equipoUsuario);
}

/// Todo el verano transcurre sobre una pantalla de espera que tapa la de
/// debajo. Entre paso y paso la liga trabaja un par de segundos, y sin esto
/// asomaba el calendario —o el menú— con sus botones de simular activos
/// sobre una liga a medio hacer.
Future<bool> _conTelonDeFondo(
  BuildContext context,
  AppDatabase db,
  String equipoUsuario,
) async {
  final navigator = Navigator.of(context);
  final telon = PageRouteBuilder<void>(
    transitionDuration: Duration.zero,
    reverseTransitionDuration: Duration.zero,
    pageBuilder: (context, _, _) => PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: Estilo.de(context).fondo,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 18),
              Text(t(context).laLigaSeMueve,
                  style: TextStyle(color: Estilo.de(context).textoTenue)),
            ],
          ),
        ),
      ),
    ),
  );
  unawaited(navigator.push(telon));
  try {
    return await _ejecutar(context, db, equipoUsuario);
  } finally {
    // Ya no está si se ha saltado al menú principal desde un paso.
    if (telon.isActive) navigator.removeRoute(telon);
  }
}

/// Enseña una pantalla del verano y espera a que se confirme. "Atrás" no
/// hace nada: antes saltaba al paso siguiente, y en Renovaciones eso era
/// perder a todos los que quedaran por firmar.
///
/// Devuelve false si se cerró sin confirmar.
Future<bool> _paso(
  BuildContext context,
  Widget Function(VoidCallback onContinuar) pantalla,
) async {
  final confirmado = await Navigator.of(context).push<bool>(
    MaterialPageRoute(
      builder: (context) => PopScope(
        canPop: false,
        child: pantalla(() {
          // Solo si sigue siendo la de encima: un segundo toque cerraría
          // también la que hay debajo.
          if (ModalRoute.of(context)?.isCurrent ?? false) {
            Navigator.of(context).pop(true);
          }
        }),
      ),
    ),
  );
  return confirmado == true && context.mounted;
}

Future<bool> _ejecutar(
  BuildContext context,
  AppDatabase db,
  String equipoUsuario,
) async {
  // Cierre de año por pasos: envejecer y retiradas, luego el draft (que
  // lo juegas tú), y solo al final se genera la temporada nueva.
  var verano = await leerVeranoPendiente(db);
  if (verano == null) {
    final temporada = await leerTemporada(db);
    if (temporada.numero >= limiteTemporadasGestion) {
      if (!context.mounted) return false;
      await mostrarLegadoSiFinDeCarrera(context, db, equipoUsuario);
      return false;
    }
    // Última ocasión de mirar los logros de este año: al cerrarlo, la
    // plantilla y el cuadro ya son otros.
    if (context.mounted) await celebrarLogros(context, db);
    // La tarjeta del año, antes de cerrarlo: después ya no quedan ni las
    // estadísticas ni el cuadro. Aquí "atrás" sí vale, que no se ha tocado
    // nada todavía.
    if (!context.mounted) return false;
    final sigue = await Navigator.of(context).push<bool>(MaterialPageRoute(
      builder: (context) => ConsejoTutorial(
        db: db,
        paso: PasoTutorial.tarjeta,
        child: TarjetaTemporadaScreen(
          db: db,
          equipoUsuario: equipoUsuario,
          onContinuar: () {
            if (ModalRoute.of(context)?.isCurrent ?? false) {
              Navigator.of(context).pop(true);
            }
          },
        ),
      ),
    ));
    if (sigue != true || !context.mounted) return false;
    await cerrarTemporada(db);
    verano = (await leerVeranoPendiente(db))!;
  }
  if (!context.mounted) return false;

  // El tecnico no toma decisiones de presidente en el verano. Se juega
  // en la misma liga y se conservan los mismos checkpoints de guardado.
  if (await leerEntrenadorUsuario(db) != null) {
    if (!context.mounted) return false;
    return _veranoDelEntrenador(context, db, verano);
  }
  if (!context.mounted) return false;

  final cierre = verano.cierre;
  var resumen = verano.resumen;
  final primero = verano.paso;
  bool toca(PasoDelVerano paso) => paso.index >= primero.index;

  // 1) Quién se retira (y si le retiras la camiseta).
  if (toca(PasoDelVerano.retirados)) {
    if (!await _paso(
        context,
        (onContinuar) => RetiradosScreen(
              db: db,
              equipoUsuario: equipoUsuario,
              cierre: cierre,
              onContinuar: onContinuar,
            ))) {
      return false;
    }
    await avanzarVerano(db, PasoDelVerano.hallDeLaFama);
    if (!context.mounted) return false;
  }

  // 2) Quién entra en el Hall of Fame: solo los nuevos, no la lista entera.
  if (toca(PasoDelVerano.hallDeLaFama)) {
    if (cierre.nuevosEnHallDeLaFama.isNotEmpty &&
        !await _paso(
            context,
            (onContinuar) => NuevosEnHallDeLaFamaScreen(
                  db: db,
                  nuevos: cierre.nuevosEnHallDeLaFama,
                  onContinuar: onContinuar,
                ))) {
      return false;
    }
    await avanzarVerano(db, PasoDelVerano.camisetas);
    if (!context.mounted) return false;
    // Una camiseta tuya colgada, o alguien de tu draft en el Hall of Fame.
    await celebrarLogros(context, db);
    if (!context.mounted) return false;
  }

  // 2b) Y qué camisetas ha colgado la liga este verano. Mismo trato que el
  // Hall of Fame: es un honor que pasaba en silencio y solo se descubría
  // meses después, entrando en Legado por tu cuenta.
  if (toca(PasoDelVerano.camisetas)) {
    if (cierre.nuevasCamisetasRetiradas.isNotEmpty &&
        !await _paso(
            context,
            (onContinuar) => CamisetasNuevasScreen(
                  nuevas: cierre.nuevasCamisetasRetiradas,
                  onContinuar: onContinuar,
                ))) {
      return false;
    }
    await avanzarVerano(db, PasoDelVerano.patrocinadores);
    if (!context.mounted) return false;
  }

  // 2c) Los patrocinadores de la temporada nueva. Van ANTES de las
  // renovaciones y de la agencia libre a propósito: el margen que dan ya
  // tiene que estar puesto cuando llegues a decidir en qué te lo gastas.
  if (toca(PasoDelVerano.patrocinadores)) {
    if (!await _paso(
        context,
        (onContinuar) => PatrocinadoresScreen(
              db: db,
              equipoUsuario: equipoUsuario,
              onContinuar: onContinuar,
            ))) {
      return false;
    }
    await avanzarVerano(db, PasoDelVerano.renovaciones);
    if (!context.mounted) return false;
  }

  // 3) Renovaciones de los contratos que se acaban.
  if (toca(PasoDelVerano.renovaciones)) {
    if (!await _paso(
        context,
        (onContinuar) => ConsejoTutorial(
              db: db,
              paso: PasoTutorial.renovaciones,
              child: RenovacionesScreen(
                db: db,
                equipoUsuario: equipoUsuario,
                onContinuar: onContinuar,
              ),
            ))) {
      return false;
    }
    await avanzarVerano(db, PasoDelVerano.draft);
    if (!context.mounted) return false;
  }

  // 4) El draft, y con él resuelto se genera la temporada nueva.
  if (toca(PasoDelVerano.draft)) {
    final rookies = await Navigator.of(context).push<List<RookieElegido>>(
      MaterialPageRoute(
        builder: (context) => ConsejoTutorial(
          db: db,
          paso: PasoTutorial.draft,
          child: DraftScreen(db: db, equipoUsuario: equipoUsuario),
        ),
      ),
    );
    if (rookies == null || !context.mounted) return false;
    resumen = await finalizarPretemporada(db, cierre, rookies);
    if (!context.mounted) return false;
    await celebrarLogros(context, db);
    if (!context.mounted) return false;
  }

  // 4.5) El banquillo, ANTES que la agencia libre de jugadores. Si tu
  // entrenador se retiró o se le acabó el contrato, lo primero que hay que
  // resolver es quién dirige: sin entrenador no se juega, igual que no se
  // juega con doce jugadores. Y va primero porque el sueldo del entrenador
  // sale de la misma masa salarial que los fichajes — saber lo que te
  // cuesta el banquillo antes de repartir el resto es el orden que tiene
  // sentido.
  if (toca(PasoDelVerano.entrenador)) {
    final sinEntrenador = await leerEntrenadorDe(db, equipoUsuario) == null;
    if (!context.mounted) return false;
    if (sinEntrenador &&
        !await _paso(
            context,
            (onContinuar) => EntrenadorScreen(
                  db: db,
                  equipoUsuario: equipoUsuario,
                  conVolver: false,
                  onContinuar: onContinuar,
                ))) {
      return false;
    }
    await avanzarVerano(db, PasoDelVerano.agenciaLibre);
    if (!context.mounted) return false;
  }

  // 5) Agencia libre: obligatorio dejar la plantilla lista para jugar. Es
  // TU ventana de mercado: hasta que no sales de aquí, los otros 29 no
  // pueden llevarse a los agentes libres de nivel.
  if (toca(PasoDelVerano.agenciaLibre)) {
    if (!await _paso(
        context,
        (onContinuar) => AgenciaLibreScreen(
              db: db,
              equipoUsuario: equipoUsuario,
              onContinuar: onContinuar,
            ))) {
      return false;
    }
    await cerrarVentanaDeAgenciaLibre(db,
        equipoUsuario: equipoUsuario,
        temporadaCerrada: cierre.temporadaCerrada,
        claseDelDraft: cierre.anioDraft);
    if (!context.mounted) return false;
  }

  // 6) Cómo queda tu plantilla de cara al año nuevo.
  if (!await _paso(
      context,
      (onContinuar) => ConsejoTutorial(
            db: db,
            paso: PasoTutorial.pretemporada,
            child: PretemporadaScreen(
              resumen: resumen!,
              equipoUsuario: equipoUsuario,
              onContinuar: onContinuar,
            ),
          ))) {
    return false;
  }
  await terminarVerano(db);

  // 7) Y el anuncio de la versión gratuita, aquí y en ningún otro sitio
  // del juego.
  //
  // Va en la ÚLTIMA línea a propósito: ya no queda ninguna pantalla del
  // cambio de temporada abierta, así que no puede caer encima de un
  // diálogo ni a mitad de una decisión. Y como esta función corre una vez
  // por año, sale uno por cambio y nunca dos seguidos.
  //
  // Si añades pasos al cambio de temporada, van ANTES de esto.
  await anuncioDeCambioDeTemporada();
  return context.mounted;
}


Future<bool> _veranoDelEntrenador(
  BuildContext context,
  AppDatabase db,
  VeranoPendiente verano,
) async {
  final cierre = verano.cierre;
  if (verano.resumen == null) {
    await avanzarDraftHastaElTurnoDe(db, null);
    final rookies = await eleccionesDelDraft(db);
    await finalizarPretemporada(db, cierre, rookies);
  }
  await cerrarVentanaDeAgenciaLibre(
    db,
    equipoUsuario: cierre.equipoUsuario,
    temporadaCerrada: cierre.temporadaCerrada,
    claseDelDraft: cierre.anioDraft,
  );
  final usuario = await leerEntrenadorUsuario(db);
  if (!context.mounted) return false;
  if (usuario != null && usuario.temporadaOfertas > usuario.temporadaDecisionLaboral) {
    if (!await _paso(
        context,
        (onContinuar) => OfertasLaboralesEntrenadorScreen(
          db: db, onContinuar: onContinuar,
        ))) {
      return false;
    }
  }
  await terminarVerano(db);
  await anuncioDeCambioDeTemporada();
  return context.mounted;
}

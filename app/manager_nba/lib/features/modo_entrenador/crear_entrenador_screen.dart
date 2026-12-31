import 'package:material_ui/material_ui.dart';

import '../../domain/habilidades_entrenador.dart';
import '../../domain/partida_entrenador.dart';
import '../../i18n/textos.dart';
import '../../shared/estilo.dart';

typedef ConfiguracionEntrenador = ({
  String nombre,
  InicioEntrenador inicio,
  HabilidadesEntrenador habilidades,
});

String nombreGrupoEntrenador(Textos textos, GrupoHabilidad grupo) =>
    switch (grupo) {
      GrupoHabilidad.gestion => textos.grupoGestion,
      GrupoHabilidad.desarrollo => textos.grupoDesarrollo,
      GrupoHabilidad.ataque => textos.grupoAtaque,
      GrupoHabilidad.tactica => textos.grupoTactica,
    };

String nombreInicioEntrenador(Textos textos, InicioEntrenador inicio) =>
    switch (inicio) {
      InicioEntrenador.libre => textos.inicioEntrenadorLibre,
      InicioEntrenador.realista => textos.inicioEntrenadorRealista,
      InicioEntrenador.retos => textos.inicioEntrenadorRetos,
      InicioEntrenador.emergencia => textos.inicioEntrenadorEmergencia,
    };

String detalleInicioEntrenador(Textos textos, InicioEntrenador inicio) =>
    switch (inicio) {
      InicioEntrenador.libre => textos.inicioEntrenadorLibreDetalle,
      InicioEntrenador.realista => textos.inicioEntrenadorRealistaDetalle,
      InicioEntrenador.retos => textos.inicioEntrenadorRetosDetalle,
      InicioEntrenador.emergencia => textos.inicioEntrenadorEmergenciaDetalle,
    };

class CrearEntrenadorScreen extends StatefulWidget {
  const CrearEntrenadorScreen({super.key});

  @override
  State<CrearEntrenadorScreen> createState() => _CrearEntrenadorScreenState();
}

class _CrearEntrenadorScreenState extends State<CrearEntrenadorScreen> {
  final _nombre = TextEditingController();
  HabilidadesEntrenador _habilidades = HabilidadesEntrenador();
  InicioEntrenador _inicio = InicioEntrenador.realista;

  @override
  void dispose() {
    _nombre.dispose();
    super.dispose();
  }

  bool _puedeSubir(HabilidadEntrenador h) =>
      _habilidades.nivel(h) < nivelMaximoHabilidad &&
      _habilidades.mejorar(h).repartoInicialValido;

  void _bajar(HabilidadEntrenador h) {
    final nuevo = _habilidades.nivel(h) - 1;
    if (nuevo < 0) return;
    setState(() {
      _habilidades = HabilidadesEntrenador({
        for (final habilidad in HabilidadEntrenador.values)
          habilidad: habilidad == h ? nuevo : _habilidades.nivel(habilidad),
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final textos = t(context);
    final estilo = Estilo.de(context);
    final completa = _habilidades.creacionCompleta &&
        _nombre.text.trim().isNotEmpty;
    return Scaffold(
      appBar: AppBar(title: Text(textos.modoEntrenadorOpcion)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 650),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextField(
                controller: _nombre,
                maxLength: 40,
                textCapitalization: TextCapitalization.words,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(labelText: textos.nombreEntrenadorUsuario),
              ),
              const SizedBox(height: 12),
              for (final inicio in InicioEntrenador.values)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: PanelCortado(
                    fondo: _inicio == inicio ? estilo.panel : estilo.panelSuave,
                    corte: 10,
                    borde: Border.all(
                        color: _inicio == inicio ? estilo.marca : estilo.linea),
                    child: Material(
                      type: MaterialType.transparency,
                      child: ListTile(
                      leading: Icon(
                        _inicio == inicio
                            ? Icons.radio_button_checked
                            : Icons.radio_button_unchecked,
                        color: _inicio == inicio ? estilo.marca : estilo.textoTenue,
                      ),
                      title: Text(nombreInicioEntrenador(textos, inicio)),
                      subtitle: Text(detalleInicioEntrenador(textos, inicio)),
                      onTap: () => setState(() => _inicio = inicio),
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              Text(mayus(textos.habilidadesDelEntrenador),
                  style: titular(estilo, tamano: 22)),
              const SizedBox(height: 8),
              Text(
                '${textos.puntosEntrenadorDisponibles}: '
                '${puntosIniciales - _habilidades.puntosInvertidos}/$puntosIniciales',
                style: titular(estilo),
              ),
              Text('${textos.puntosEntrenadorLibres}: '
                  '${puntosLibresIniciales - _habilidades.puntosLibresUtilizados}'),
              for (final grupo in GrupoHabilidad.values) ...[
                const SizedBox(height: 12),
                PanelCortado(
                  fondo: estilo.panel,
                  corte: 10,
                  borde: Border.all(color: estilo.linea),
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(8),
                          child: Text(
                            '${nombreGrupoEntrenador(textos, grupo)} '
                            '${_habilidades.puntosDelGrupo(grupo)}/$puntosPorGrupoIniciales',
                            style: titular(estilo),
                          ),
                        ),
                        for (final h in HabilidadEntrenador.values.where(
                            (h) => h.grupo == grupo))
                          Row(
                            children: [
                              Expanded(child: Text(textos.nombreHabilidadEntrenador(h))),
                              IconButton(
                                tooltip: textos.nombreHabilidadEntrenador(h),
                                key: ValueKey('bajar_${h.name}'),
                                icon: const Icon(Icons.remove_circle_outline),
                                onPressed: _habilidades.nivel(h) > 0
                                    ? () => _bajar(h)
                                    : null,
                              ),
                              Text('${_habilidades.nivel(h)}/$nivelMaximoHabilidad'),
                              IconButton(
                                tooltip: textos.nombreHabilidadEntrenador(h),
                                key: ValueKey('subir_${h.name}'),
                                icon: const Icon(Icons.add_circle_outline),
                                onPressed: _puedeSubir(h)
                                    ? () => setState(() {
                                          _habilidades = _habilidades.mejorar(h);
                                        })
                                    : null,
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              BotonPrincipal(
                texto: textos.continuar,
                color: estilo.marca,
                icono: Icons.arrow_forward,
                onTap: completa
                    ? () => Navigator.pop<ConfiguracionEntrenador>(context, (
                          nombre: _nombre.text.trim(),
                          inicio: _inicio,
                          habilidades: _habilidades,
                        ))
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

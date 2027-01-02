import 'package:flutter_test/flutter_test.dart';
import 'package:manager_nba/domain/liga_de_carrera.dart';

void main() {
  test('la oferta diferencia el papel real en equipos de distinto nivel', () {
    expect(previsionRolJugador(90, 78).rol, RolPrevistoJugador.estrella);
    expect(previsionRolJugador(90, 90).rol, RolPrevistoJugador.titular);
    expect(previsionRolJugador(79, 78).rol, RolPrevistoJugador.titular);
    expect(previsionRolJugador(79, 90).rol, RolPrevistoJugador.rotacion);
    expect(previsionRolJugador(65, 90).rol, RolPrevistoJugador.suplente);
    for (final nivel in [78.0, 84.0, 90.0]) {
      for (var media = 60; media <= 99; media++) {
        final prevision = previsionRolJugador(media, nivel);
        expect(prevision.minutos, minutosDelProtagonista(media, nivel));
        expect(prevision.rol == RolPrevistoJugador.estrella,
            esEstrellaAtaqueJugador(media, nivel));
      }
    }
  });
}

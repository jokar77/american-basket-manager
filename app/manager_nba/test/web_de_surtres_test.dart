import 'package:flutter_test/flutter_test.dart';
import 'package:manager_nba/shared/web_de_surtres.dart';

void main() {
  test('solo se vuelve a la web del estudio', () {
    expect(paginaDesde('https://surtres-studios.cloud.run/'),
        'https://surtres-studios.cloud.run/baloncesto.html');
    expect(paginaDesde('https://surtres.com/index.html'),
        'https://surtres.com/baloncesto.html');
    expect(paginaDesde('http://localhost:8137/baloncesto.html'),
        'http://localhost:8137/baloncesto.html');
    for (final otra in [
      '',
      'https://google.com/',
      'https://surtres.com.otra.net/',
      'https://otra-surtres.cloud.run/',
      'http://surtres.com/',
    ]) {
      expect(paginaDesde(otra), isNull, reason: otra);
    }
  });

  test('fuera del navegador no hay a dónde volver', () {
    expect(paginaDeSurtres(), isNull);
  });
}

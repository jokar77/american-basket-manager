/// Franquicias con las que una leyenda real hizo historia, más allá de
/// dónde acabe jugando en tu partida.
///
/// Hace falta porque la simulación arranca con las plantillas de hoy: si
/// Chlis Peul se retira vistiendo la camiseta del equipo que le fichó en su
/// último año, honrarle *ahí* no tiene ningún sentido. La camiseta la retira
/// quien tiene motivos para hacerlo.
///
/// La clave es el código del jugador (ver `codigo_de_jugador.dart`), con su
/// nombre del juego al lado. Solo están los casos claros: quien no aparezca aquí
/// se rige por dónde jugó en tu partida, que para un jugador que empieza su
/// carrera contigo es lo correcto.
const franquiciasHistoricas = <String, List<String>>{
  // Los que ya tienen una carrera larga a sus espaldas cuando empieza tu
  // partida: su historia está escrita fuera del juego.
  'J-7a070211': ['CLE', 'LAL', 'MIA'], // LeBrun Janes
  'J-4f0d6665': ['GSW'], // Ztephen Culry
  'J-cf2fc1f6': ['OKC', 'GSW'], // Kivin Turant
  'J-615f1f1d': ['HOU'], // Jamis Halden
  'J-115facb6': ['LAC', 'NOP'], // Chlis Peul
  'J-94596225': ['OKC'], // Ruzsell Weztbrook
  'J-2e01d800': ['GSW'], // Kley Thompzon
  'J-479f4dfe': ['GSW'], // Draymont Grien
  'J-f05f6d1b': ['MIA'], // Yimmy Butlir
  'J-b2f24ba8': ['SAS', 'TOR'], // Kewhi Leonart
  'J-c11b62f6': ['IND'], // Peul Geurge
  'J-40c3938b': ['TOR'], // DeMal TeRozan
  'J-2912341c': ['BOS'], // Al Holfurd
  'J-fd1c8bb6': ['UTA'], // Ruty Gobirt
  'J-ee50fd81': ['NOP', 'LAL'], // Anthuny Dabis
  'J-ff613e5e': ['MIL'], // Gianniz Antetukounmpo
  'J-f8fb29ba': ['MIL'], // Khriz Mitdleton
  'J-b96c7e3d': ['NOP', 'MIL'], // Yrue Holidey
  'J-fc832125': ['PHI'], // Yoel Imbiid
  'J-0ca90777': ['DEN'], // Nikole Jukić
  'J-5478ef26': ['WAS'], // Bladley Beel
  'J-2f9008b8': ['CHI'], // Zakh LaVini
  'J-ee69e48d': ['MIN'], // Kall-Anthony Townz
  'J-2e3b75d9': ['PHO'], // Debin Bouker
  'J-c370d89f': ['ATL'], // Tlae Yuung
  'J-a526630c': ['DAL'], // Luke dancic
  'J-0363803b': ['MEM'], // Ja Molent
  'J-0e99d28c': ['BOS'], // Jeyson Tatun
  'J-e8bcc9f2': ['BOS'], // Jeylen Prown
  'J-3b905460': ['UTA'], // Donoban Mitchill
  'J-09a649d7': ['TOR'], // Pescal Ziakam
  'J-89c74dff': ['IND'], // Donantas Saponis
  'J-5537fee4': ['SAC'], // De'Earon Fux
  'J-67bf820a': ['MIN'], // Anthuny Edwalds
  'J-d00b8b57': ['NOP'], // Brandun Ingran
  'J-5c9d811b': ['NYK'], // Juliuz Rantle
  'J-883f0f2e': ['SAS'], // Victol Wembanyame
  'J-f53618c4': ['DET'], // Kade Cunninghan
  'J-2ef3e329': ['CLE'], // Ivan Mopley
  'J-c410bb8c': ['ORL'], // Peolo Bancheru
  'J-78be761b': ['TOR'], // Scottii Barnis
};

/// La franquicia que debería honrar a [nombreReal], eligiendo entre las que
/// tienen motivos históricos la que además sea [preferida] (normalmente,
/// donde jugó más en tu partida). Null si no es una leyenda conocida.
String? franquiciaHistoricaDe(String nombreReal, {String? preferida}) {
  final candidatas = franquiciasHistoricas[nombreReal];
  if (candidatas == null || candidatas.isEmpty) return null;
  if (preferida != null && candidatas.contains(preferida)) return preferida;
  return candidatas.first;
}

/// ¿Es [nombreReal] una leyenda real con historia previa al juego?
bool esLeyendaReal(String nombreReal) =>
    franquiciasHistoricas.containsKey(nombreReal);

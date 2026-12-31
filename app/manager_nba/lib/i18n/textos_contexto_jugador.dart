/// Traducción de los eventos contextuales del Modo Jugador.
/// Cada resultado conserva los índices de las opciones del dominio.
class TextoContextoJugador {
  final String titulo;
  final String descripcion;
  final List<String> opciones;
  final List<List<String>> desenlaces;

  const TextoContextoJugador(
    this.titulo,
    this.descripcion,
    this.opciones,
    this.desenlaces,
  );
}

const contextoJugadorEs = <String, TextoContextoJugador>{
  'defender_corona': TextoContextoJugador(
    'Defender la corona',
    'Acabas de ganar el campeonato. Todos esperan que vuelvas a hacerlo.',
    ['Conservar la rutina', 'Preparar una nueva versión de tu juego'],
    [
      ['Mantienes la estabilidad.', 'La experiencia del título te da confianza.'],
      ['Tu nuevo repertorio sorprende a los rivales.', 'Pierdes automatismos que ya funcionaban.'],
    ],
  ),
  'nuevo_vestuario': TextoContextoJugador(
    'Un nuevo vestuario',
    'Has cambiado de equipo desde la temporada anterior. Toca ganarse un sitio.',
    ['Escuchar a los compañeros', 'Imponer tu estilo desde el primer día'],
    [
      ['Te adaptas poco a poco.', 'La química del equipo crece.'],
      ['Tu iniciativa acelera la adaptación.', 'Cuesta encontrar tu sitio en el nuevo sistema.'],
    ],
  ),
  'peso_mvp': TextoContextoJugador(
    'El peso del MVP',
    'La pasada temporada te eligieron MVP. Ahora te estudian más que nunca.',
    ['Pulir tus fundamentos', 'Desarrollar recursos inesperados'],
    [
      ['Mantienes tu nivel.', 'Los detalles marcan la diferencia.'],
      ['Tienes nuevas respuestas ante las defensas.', 'El cambio te resta eficacia.'],
    ],
  ),
  'primavera_corta': TextoContextoJugador(
    'Una primavera demasiado corta',
    'La temporada anterior acabó sin clasificarse para playoffs. Quieres que esta sea diferente.',
    ['Revisar tus puntos débiles', 'Cambiar por completo tu preparación'],
    [
      ['Identificas qué mejorar.', 'El trabajo paciente da resultado.'],
      ['La nueva preparación te devuelve el impulso.', 'La nueva rutina te hace perder el ritmo.'],
    ],
  ),
};

const contextoJugadorEn = <String, TextoContextoJugador>{
  'defender_corona': TextoContextoJugador(
    'Defending the crown',
    'You just won the championship. Everyone expects you to do it again.',
    ['Keep your routine', 'Reinvent your game'],
    [
      ['You stay steady.', 'The title gives you confidence.'],
      ['Your new skills catch rivals off guard.', 'You lose habits that were already working.'],
    ],
  ),
  'nuevo_vestuario': TextoContextoJugador(
    'A new locker room',
    'You have changed teams since last season. Time to earn your place.',
    ['Listen to your teammates', 'Set the tone from day one'],
    [
      ['You settle in gradually.', 'Team chemistry improves.'],
      ['Your initiative accelerates your adjustment.', 'You struggle to find your role in the new system.'],
    ],
  ),
  'peso_mvp': TextoContextoJugador(
    'The weight of the MVP',
    'You were voted MVP last season. Opponents study you more than ever.',
    ['Polish your fundamentals', 'Develop unexpected moves'],
    [
      ['You maintain your level.', 'The small details make a difference.'],
      ['You have new answers to opposing defenses.', 'The changes hurt your efficiency.'],
    ],
  ),
  'primavera_corta': TextoContextoJugador(
    'A spring cut short',
    'Last season ended without a playoff berth. You want this one to be different.',
    ['Review your weaknesses', 'Overhaul your preparation'],
    [
      ['You identify what to improve.', 'Patient work pays off.'],
      ['The new approach restores your momentum.', 'The new routine disrupts your rhythm.'],
    ],
  ),
};

const contextoJugadorFr = <String, TextoContextoJugador>{
  'defender_corona': TextoContextoJugador(
    'Défendre la couronne',
    'Tu viens de remporter le championnat. Tout le monde attend un nouveau titre.',
    ['Garder ta routine', 'Réinventer ton jeu'],
    [
      ['Tu restes régulier.', 'Le titre te donne confiance.'],
      ['Ton nouveau jeu surprend tes adversaires.', 'Tu perds des automatismes qui fonctionnaient.'],
    ],
  ),
  'nuevo_vestuario': TextoContextoJugador(
    'Un nouveau vestiaire',
    'Tu as changé d’équipe depuis la saison dernière. Il faut gagner ta place.',
    ['Écouter tes coéquipiers', 'Imposer ton style dès le premier jour'],
    [
      ['Tu t’adaptes progressivement.', 'La cohésion de l’équipe progresse.'],
      ['Ton initiative accélère ton adaptation.', 'Tu peines à trouver ta place dans le système.'],
    ],
  ),
  'peso_mvp': TextoContextoJugador(
    'Le poids du MVP',
    'Tu as été élu MVP la saison dernière. Tes adversaires t’étudient plus que jamais.',
    ['Perfectionner tes fondamentaux', 'Développer des gestes inattendus'],
    [
      ['Tu maintiens ton niveau.', 'Les détails font la différence.'],
      ['Tu as de nouvelles réponses face aux défenses.', 'Les changements réduisent ton efficacité.'],
    ],
  ),
  'primavera_corta': TextoContextoJugador(
    'Un printemps écourté',
    'La saison dernière s’est terminée sans qualification en playoffs. Tu veux changer cela.',
    ['Analyser tes points faibles', 'Revoir toute ta préparation'],
    [
      ['Tu identifies tes axes de progrès.', 'Le travail patient porte ses fruits.'],
      ['La nouvelle préparation te relance.', 'La nouvelle routine casse ton rythme.'],
    ],
  ),
};

const contextoJugadorPt = <String, TextoContextoJugador>{
  'defender_corona': TextoContextoJugador(
    'Defender a coroa',
    'Você acabou de ganhar o campeonato. Todos esperam que você repita o feito.',
    ['Manter a rotina', 'Reinventar seu jogo'],
    [
      ['Você mantém a estabilidade.', 'O título dá confiança.'],
      ['Seu novo repertório surpreende os rivais.', 'Você perde hábitos que já funcionavam.'],
    ],
  ),
  'nuevo_vestuario': TextoContextoJugador(
    'Um novo vestiário',
    'Você mudou de equipe desde a última temporada. É hora de conquistar seu espaço.',
    ['Ouvir os companheiros', 'Impor seu estilo desde o primeiro dia'],
    [
      ['Você se adapta aos poucos.', 'A química do time melhora.'],
      ['Sua iniciativa acelera a adaptação.', 'É difícil encontrar seu papel no novo sistema.'],
    ],
  ),
  'peso_mvp': TextoContextoJugador(
    'O peso do MVP',
    'Você foi eleito MVP na última temporada. Os rivais estudam seu jogo mais do que nunca.',
    ['Aprimorar os fundamentos', 'Desenvolver jogadas inesperadas'],
    [
      ['Você mantém seu nível.', 'Os detalhes fazem a diferença.'],
      ['Você encontra novas respostas às defesas.', 'A mudança reduz sua eficiência.'],
    ],
  ),
  'primavera_corta': TextoContextoJugador(
    'Uma primavera curta',
    'A última temporada terminou sem vaga nos playoffs. Você quer mudar isso.',
    ['Rever seus pontos fracos', 'Mudar toda a preparação'],
    [
      ['Você identifica o que melhorar.', 'O trabalho paciente dá resultado.'],
      ['A nova preparação devolve seu ritmo.', 'A nova rotina atrapalha seu ritmo.'],
    ],
  ),
};

const contextoJugadorDe = <String, TextoContextoJugador>{
  'defender_corona': TextoContextoJugador(
    'Die Krone verteidigen',
    'Du hast gerade die Meisterschaft gewonnen. Alle erwarten eine Wiederholung.',
    ['Die Routine beibehalten', 'Dein Spiel neu erfinden'],
    [
      ['Du bleibst konstant.', 'Der Titel gibt dir Selbstvertrauen.'],
      ['Deine neuen Fähigkeiten überraschen die Gegner.', 'Bewährte Abläufe gehen verloren.'],
    ],
  ),
  'nuevo_vestuario': TextoContextoJugador(
    'Eine neue Kabine',
    'Seit letzter Saison hast du das Team gewechselt. Jetzt musst du dir deinen Platz verdienen.',
    ['Den Mitspielern zuhören', 'Von Anfang an deinen Stil zeigen'],
    [
      ['Du gewöhnst dich langsam ein.', 'Das Zusammenspiel verbessert sich.'],
      ['Deine Initiative erleichtert die Anpassung.', 'Du findest schwer ins neue System.'],
    ],
  ),
  'peso_mvp': TextoContextoJugador(
    'Die Last des MVP',
    'Letzte Saison wurdest du zum MVP gewählt. Die Gegner analysieren dich intensiver denn je.',
    ['Die Grundlagen verbessern', 'Überraschende neue Spielzüge entwickeln'],
    [
      ['Du hältst dein Niveau.', 'Die Details machen den Unterschied.'],
      ['Du findest neue Antworten auf die Verteidigung.', 'Die Umstellung kostet Effizienz.'],
    ],
  ),
  'primavera_corta': TextoContextoJugador(
    'Ein zu kurzer Frühling',
    'Letzte Saison endete ohne Playoff-Teilnahme. Diesmal soll es anders sein.',
    ['Deine Schwächen analysieren', 'Die Vorbereitung komplett umstellen'],
    [
      ['Du erkennst, was besser werden muss.', 'Geduldige Arbeit zahlt sich aus.'],
      ['Die neue Vorbereitung gibt dir Auftrieb.', 'Die neue Routine bringt dich aus dem Takt.'],
    ],
  ),
};

const contextoJugadorIt = <String, TextoContextoJugador>{
  'defender_corona': TextoContextoJugador(
    'Difendere la corona',
    'Hai appena vinto il campionato. Tutti si aspettano il bis.',
    ['Mantenere la routine', 'Reinventare il tuo gioco'],
    [
      ['Mantieni la continuità.', 'Il titolo ti dà fiducia.'],
      ['Le nuove abilità sorprendono gli avversari.', 'Perdi automatismi già efficaci.'],
    ],
  ),
  'nuevo_vestuario': TextoContextoJugador(
    'Un nuovo spogliatoio',
    'Hai cambiato squadra dalla scorsa stagione. Devi conquistarti il tuo posto.',
    ['Ascoltare i compagni', 'Imporre il tuo stile dal primo giorno'],
    [
      ['Ti adatti gradualmente.', 'L’intesa della squadra migliora.'],
      ['La tua iniziativa accelera l’adattamento.', 'Fai fatica a trovare il tuo ruolo.'],
    ],
  ),
  'peso_mvp': TextoContextoJugador(
    'Il peso del MVP',
    'La scorsa stagione sei stato eletto MVP. Gli avversari ti studiano più che mai.',
    ['Affinare i fondamentali', 'Sviluppare mosse inattese'],
    [
      ['Mantieni il tuo livello.', 'I dettagli fanno la differenza.'],
      ['Hai nuove risposte contro le difese.', 'Il cambiamento riduce la tua efficacia.'],
    ],
  ),
  'primavera_corta': TextoContextoJugador(
    'Una primavera troppo corta',
    'La scorsa stagione è finita senza qualificazione ai playoff. Vuoi che vada diversamente.',
    ['Esaminare i punti deboli', 'Cambiare tutta la preparazione'],
    [
      ['Capisci dove migliorare.', 'Il lavoro paziente dà risultati.'],
      ['La nuova preparazione ti ridà slancio.', 'La nuova routine ti fa perdere il ritmo.'],
    ],
  ),
};

const contextoJugadorZh = <String, TextoContextoJugador>{
  'defender_corona': TextoContextoJugador(
    '卫冕之路',
    '你刚刚夺得总冠军，所有人都期待你再次登顶。',
    ['保持原有训练计划', '重塑比赛风格'],
    [
      ['你保持了稳定。', '冠军让你更有信心。'],
      ['新的技术打了对手一个措手不及。', '你失去了一些原本有效的习惯。'],
    ],
  ),
  'nuevo_vestuario': TextoContextoJugador(
    '新的更衣室',
    '你在上赛季之后换了球队，需要争取自己的位置。',
    ['倾听新队友', '从第一天就展现自己的风格'],
    [
      ['你逐渐适应新环境。', '球队默契有所提升。'],
      ['你的主动性加快了适应过程。', '你很难在新体系中找到自己的角色。'],
    ],
  ),
  'peso_mvp': TextoContextoJugador(
    'MVP的压力',
    '你上赛季当选MVP，对手比以往任何时候都更深入地研究你。',
    ['打磨基本功', '开发出人意料的新招式'],
    [
      ['你保持了竞技水平。', '细节带来了改变。'],
      ['面对防守你有了新的应对方式。', '变化降低了你的效率。'],
    ],
  ),
  'primavera_corta': TextoContextoJugador(
    '提前结束的春天',
    '上赛季球队未能进入季后赛，你希望新赛季有所不同。',
    ['分析自己的弱点', '彻底改变备战方式'],
    [
      ['你找到了需要改善的地方。', '耐心的训练取得了成效。'],
      ['新的准备方式让你恢复了势头。', '新习惯打乱了你的节奏。'],
    ],
  ),
};

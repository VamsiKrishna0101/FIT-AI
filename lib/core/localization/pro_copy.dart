// Free and Pro copy. Prices always come from the store, never from here.
const proCopyLocales = ['de', 'fr', 'sv', 'no', 'da', 'nl', 'es', 'it'];
const proCopy = <String, List<String>>{
  'Train free.\nGo further with Pro.': [
    'Kostenlos trainieren.\nMit Pro weiterkommen.',
    'Entraînez-vous gratuitement.\nAllez plus loin avec Pro.',
    'Träna gratis.\nKom längre med Pro.',
    'Tren gratis.\nKom lenger med Pro.',
    'Træn gratis.\nKom længere med Pro.',
    'Train gratis.\nKom verder met Pro.',
    'Entrena gratis.\nLlega más lejos con Pro.',
    'Allenati gratis.\nVai oltre con Pro.'
  ],
  'Free': [
    'Gratis',
    'Gratuit',
    'Gratis',
    'Gratis',
    'Gratis',
    'Gratis',
    'Gratis',
    'Gratis'
  ],
  'Workouts and set logging': [
    'Workouts und Sätze',
    'Séances et suivi des séries',
    'Träningspass och set',
    'Økter og sett',
    'Træning og sæt',
    'Workouts en sets bijhouden',
    'Entrenamientos y series',
    'Allenamenti e serie'
  ],
  'Progress and Mochi XP': [
    'Fortschritt und Mochi-XP',
    'Progrès et XP Mochi',
    'Framsteg och Mochi-XP',
    'Fremgang og Mochi-XP',
    'Fremskridt og Mochi-XP',
    'Voortgang en Mochi-XP',
    'Progreso y XP de Mochi',
    'Progressi e XP di Mochi'
  ],
  'AI weekly plans': [
    'KI-Wochenpläne',
    'Programmes hebdo par IA',
    'AI-veckoplaner',
    'AI-ukeplaner',
    'AI-ugeplaner',
    'AI-weekplannen',
    'Planes semanales con IA',
    'Piani settimanali con IA'
  ],
  'Food and water tracking': [
    'Essen und Wasser',
    'Repas et hydratation',
    'Mat och vatten',
    'Mat og vann',
    'Mad og vand',
    'Eten en water bijhouden',
    'Comidas y agua',
    'Pasti e acqua'
  ],
  'Recovery check-ins': [
    'Erholungs-Check-ins',
    'Bilans de récupération',
    'Återhämtningskoll',
    'Restitusjonssjekk',
    'Restitutionstjek',
    'Herstelcheck-ins',
    'Control de recuperación',
    'Check-in sul recupero'
  ],
  'Saved routines': [
    'Gespeicherte Routinen',
    'Routines enregistrées',
    'Sparade rutiner',
    'Lagrede rutiner',
    'Gemte rutiner',
    'Bewaarde routines',
    'Rutinas guardadas',
    'Routine salvate'
  ],
  'Mochi shop': [
    'Mochi-Shop',
    'Boutique Mochi',
    'Mochi-butik',
    'Mochi-butikk',
    'Mochi-butik',
    'Mochi-shop',
    'Tienda de Mochi',
    'Negozio di Mochi'
  ],
  '12 months of full Pro': [
    '12 Monate Pro komplett',
    '12 mois de Pro complet',
    '12 månader med hela Pro',
    '12 måneder med hele Pro',
    '12 måneder med hele Pro',
    '12 maanden volledig Pro',
    '12 meses de Pro completo',
    '12 mesi di Pro completo'
  ],
  '1 month of full Pro': [
    '1 Monat Pro komplett',
    '1 mois de Pro complet',
    '1 månad med hela Pro',
    '1 måned med hele Pro',
    '1 måned med hele Pro',
    '1 maand volledig Pro',
    '1 mes de Pro completo',
    '1 mese di Pro completo'
  ],
  'Continue free': [
    'Kostenlos fortfahren',
    'Continuer gratuitement',
    'Fortsätt gratis',
    'Fortsett gratis',
    'Fortsæt gratis',
    'Gratis doorgaan',
    'Continuar gratis',
    'Continua gratis'
  ],
  'Renews automatically until canceled. Cancel in {store} settings at least 24 hours before renewal.':
      [
    'Verlängert sich automatisch bis zur Kündigung. Kündige mindestens 24 Stunden vor der Verlängerung in den {store}-Einstellungen.',
    'Renouvellement automatique jusqu’à résiliation. Résiliez dans les réglages {store} au moins 24 heures avant le renouvellement.',
    'Förnyas automatiskt tills du säger upp. Säg upp i inställningarna för {store} minst 24 timmar före förnyelsen.',
    'Fornyes automatisk til du sier opp. Si opp i innstillingene for {store} minst 24 timer før fornyelsen.',
    'Fornyes automatisk, indtil du opsiger. Opsig i indstillingerne for {store} mindst 24 timer før fornyelsen.',
    'Wordt automatisch verlengd tot je opzegt. Zeg minstens 24 uur voor de verlenging op in de {store}-instellingen.',
    'Se renueva automáticamente hasta que canceles. Cancela en los ajustes de {store} al menos 24 horas antes de la renovación.',
    'Si rinnova automaticamente fino alla disdetta. Disdici nelle impostazioni di {store} almeno 24 ore prima del rinnovo.'
  ],
  'Restore': [
    'Wiederherstellen',
    'Restaurer',
    'Återställ',
    'Gjenopprett',
    'Gendan',
    'Herstellen',
    'Restaurar',
    'Ripristina'
  ],
  'Let Mochi plan your week': [
    'Lass Mochi deine Woche planen',
    'Laissez Mochi planifier votre semaine',
    'Låt Mochi planera din vecka',
    'La Mochi planlegge uken din',
    'Lad Mochi planlægge din uge',
    'Laat Mochi je week plannen',
    'Deja que Mochi planifique tu semana',
    'Lascia che Mochi pianifichi la tua settimana'
  ],
  'A new plan each week, built around your goal, your days and your equipment.':
      [
    'Jede Woche ein neuer Plan, abgestimmt auf dein Ziel, deine Tage und deine Geräte.',
    'Un nouveau programme chaque semaine, selon votre objectif, vos jours et votre matériel.',
    'En ny plan varje vecka, anpassad efter ditt mål, dina dagar och din utrustning.',
    'En ny plan hver uke, tilpasset målet, dagene og utstyret ditt.',
    'En ny plan hver uge, tilpasset dit mål, dine dage og dit udstyr.',
    'Elke week een nieuw plan, afgestemd op je doel, je dagen en je materiaal.',
    'Un plan nuevo cada semana, según tu objetivo, tus días y tu equipo.',
    'Un nuovo piano ogni settimana, in base a obiettivo, giorni e attrezzatura.'
  ],
  'Track your food and water': [
    'Behalte Essen und Wasser im Blick',
    'Suivez vos repas et votre hydratation',
    'Följ din mat och ditt vatten',
    'Følg med på mat og vann',
    'Hold styr på mad og vand',
    'Houd je eten en water bij',
    'Registra tu comida y tu agua',
    'Tieni traccia di pasti e acqua'
  ],
  'Log meals and water, and see your calories and protein each day.': [
    'Trage Mahlzeiten und Wasser ein und sieh täglich deine Kalorien und dein Protein.',
    'Notez vos repas et votre eau, et voyez vos calories et protéines chaque jour.',
    'Logga måltider och vatten och se dina kalorier och ditt protein varje dag.',
    'Logg måltider og vann, og se kalorier og protein hver dag.',
    'Registrer måltider og vand, og se dine kalorier og protein hver dag.',
    'Log maaltijden en water en zie elke dag je calorieën en eiwitten.',
    'Registra comidas y agua, y mira tus calorías y proteínas cada día.',
    'Registra pasti e acqua e vedi ogni giorno calorie e proteine.'
  ],
  'Know when you are ready': [
    'Wisse, wann du bereit bist',
    'Sachez quand vous êtes prêt',
    'Vet när du är redo',
    'Vit når du er klar',
    'Vid, hvornår du er klar',
    'Weet wanneer je er klaar voor bent',
    'Descubre cuándo estás a punto',
    'Scopri quando sei al massimo'
  ],
  'Log your sleep and soreness, and train at the right level each day.': [
    'Trage Schlaf und Muskelkater ein und trainiere jeden Tag passend.',
    'Notez votre sommeil et vos courbatures, et entraînez-vous au bon niveau.',
    'Logga sömn och träningsvärk och träna på rätt nivå varje dag.',
    'Logg søvn og stølhet, og tren på riktig nivå hver dag.',
    'Registrer søvn og ømhed, og træn på det rette niveau hver dag.',
    'Log je slaap en spierpijn en train elke dag op het juiste niveau.',
    'Registra tu sueño y tus agujetas, y entrena al nivel adecuado cada día.',
    'Registra sonno e indolenzimento e allenati ogni giorno al livello giusto.'
  ],
  'Save it once. Repeat it anytime.': [
    'Einmal speichern. Jederzeit wiederholen.',
    'Enregistrez une fois. Répétez à volonté.',
    'Spara en gång. Upprepa när som helst.',
    'Lagre én gang. Gjenta når som helst.',
    'Gem én gang. Gentag når som helst.',
    'Eén keer bewaren. Altijd herhalen.',
    'Guarda una vez. Repite cuando quieras.',
    'Salva una volta. Ripeti quando vuoi.'
  ],
  'Keep your favorite workouts and start them again on any day.': [
    'Behalte deine Lieblingsworkouts und starte sie an jedem Tag neu.',
    'Gardez vos séances préférées et relancez-les n’importe quel jour.',
    'Behåll dina favoritpass och starta dem igen vilken dag som helst.',
    'Behold favorittøktene dine og start dem igjen når som helst.',
    'Behold dine yndlingstræninger, og start dem igen på en hvilken som helst dag.',
    'Bewaar je favoriete workouts en start ze op elke dag opnieuw.',
    'Conserva tus entrenamientos favoritos y empiézalos de nuevo cualquier día.',
    'Conserva i tuoi allenamenti preferiti e riavviali in qualsiasi giorno.'
  ],
  'Make the week your own': [
    'Gestalte deine Woche selbst',
    'Organisez votre semaine',
    'Gör veckan till din egen',
    'Gjør uken til din egen',
    'Gør ugen til din egen',
    'Maak de week van jou',
    'Haz tuya la semana',
    'Organizza la tua settimana'
  ],
  'Move training days, set rest days and rename workouts.': [
    'Verschiebe Trainingstage, plane Ruhetage und benenne Workouts um.',
    'Déplacez vos jours d’entraînement, fixez vos jours de repos et renommez vos séances.',
    'Flytta träningsdagar, välj vilodagar och byt namn på pass.',
    'Flytt treningsdager, velg hviledager og gi øktene nytt navn.',
    'Flyt træningsdage, vælg hviledage, og omdøb træninger.',
    'Verplaats trainingsdagen, kies rustdagen en hernoem workouts.',
    'Mueve días de entrenamiento, elige días de descanso y renombra entrenamientos.',
    'Sposta i giorni di allenamento, scegli i giorni di riposo e rinomina gli allenamenti.'
  ],
  'Give Mochi a new look': [
    'Gib Mochi einen neuen Look',
    'Offrez un nouveau look à Mochi',
    'Ge Mochi en ny look',
    'Gi Mochi en ny stil',
    'Giv Mochi et nyt look',
    'Geef Mochi een nieuwe look',
    'Dale a Mochi un nuevo look',
    'Dai a Mochi un nuovo look'
  ],
  'Spend the Aura you earn on outfits and transformations.': [
    'Tausche deine verdiente Aura gegen Outfits und Verwandlungen.',
    'Échangez l’Aura gagnée contre des tenues et des transformations.',
    'Använd din intjänade Aura till kläder och förvandlingar.',
    'Bruk Auraen du tjener på antrekk og forvandlinger.',
    'Brug den Aura, du optjener, på outfits og forvandlinger.',
    'Besteed je verdiende Aura aan outfits en transformaties.',
    'Gasta el Aura que ganas en atuendos y transformaciones.',
    'Spendi l’Aura che guadagni in outfit e trasformazioni.'
  ],
  'Includes AI weekly plans, food and water tracking, recovery check-ins, saved routines and the Mochi shop.':
      [
    'Enthält KI-Wochenpläne, Essen und Wasser, Erholungs-Check-ins, gespeicherte Routinen und den Mochi-Shop.',
    'Comprend les programmes hebdo par IA, les repas et l’hydratation, les bilans de récupération, les routines enregistrées et la boutique Mochi.',
    'Innehåller AI-veckoplaner, mat och vatten, återhämtningskoll, sparade rutiner och Mochi-butiken.',
    'Inkluderer AI-ukeplaner, mat og vann, restitusjonssjekk, lagrede rutiner og Mochi-butikken.',
    'Indeholder AI-ugeplaner, mad og vand, restitutionstjek, gemte rutiner og Mochi-butikken.',
    'Bevat AI-weekplannen, eten en water bijhouden, herstelcheck-ins, bewaarde routines en de Mochi-shop.',
    'Incluye planes semanales con IA, comidas y agua, control de recuperación, rutinas guardadas y la tienda de Mochi.',
    'Include piani settimanali con IA, pasti e acqua, check-in sul recupero, routine salvate e il negozio di Mochi.'
  ],
  'This is part of Pro': [
    'Das gehört zu Pro',
    'Cela fait partie de Pro',
    'Det här ingår i Pro',
    'Dette er en del av Pro',
    'Det er en del af Pro',
    'Dit hoort bij Pro',
    'Esto es parte de Pro',
    'Questo fa parte di Pro'
  ],
  'Get weekly plans, food and water tracking, recovery and saved routines.': [
    'Hol dir Wochenpläne, Essen und Wasser, Erholung und gespeicherte Routinen.',
    'Obtenez programmes hebdo, repas et hydratation, récupération et routines enregistrées.',
    'Få veckoplaner, mat och vatten, återhämtning och sparade rutiner.',
    'Få ukeplaner, mat og vann, restitusjon og lagrede rutiner.',
    'Få ugeplaner, mad og vand, restitution og gemte rutiner.',
    'Krijg weekplannen, eten en water, herstel en bewaarde routines.',
    'Consigue planes semanales, comidas y agua, recuperación y rutinas guardadas.',
    'Ottieni piani settimanali, pasti e acqua, recupero e routine salvate.'
  ],
};
String? proTranslation(String locale, String source) {
  final index = proCopyLocales.indexOf(locale);
  return index < 0 ? null : proCopy[source]?[index];
}

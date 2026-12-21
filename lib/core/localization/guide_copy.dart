// Copy for the free, ready-made workout guides.
const guideCopyLocales = ['de', 'fr', 'sv', 'no', 'da', 'nl', 'es', 'it'];
const guideCopy = <String, List<String>>{
  'Workout guides': [
    'Trainingspläne',
    'Programmes prêts à suivre',
    'Träningsguider',
    'Treningsguider',
    'Træningsguider',
    'Trainingsgidsen',
    'Guías de entrenamiento',
    'Guide di allenamento'
  ],
  'Ready-made weeks for gym and home': [
    'Fertige Wochen für Studio und Zuhause',
    'Des semaines prêtes pour la salle et la maison',
    'Färdiga veckor för gym och hemma',
    'Ferdige uker for gym og hjemme',
    'Færdige uger til gym og hjemme',
    'Kant-en-klare weken voor gym en thuis',
    'Semanas listas para gimnasio y casa',
    'Settimane pronte per palestra e casa'
  ],
  'Expert': [
    'Profi',
    'Expert',
    'Expert',
    'Ekspert',
    'Ekspert',
    'Expert',
    'Experto',
    'Esperto'
  ],
  'Gym': [
    'Studio',
    'Salle',
    'Gym',
    'Gym',
    'Gym',
    'Gym',
    'Gimnasio',
    'Palestra'
  ],
  'At home': [
    'Zuhause',
    'À la maison',
    'Hemma',
    'Hjemme',
    'Hjemme',
    'Thuis',
    'En casa',
    'A casa'
  ],
  'Gym + home': [
    'Studio + Zuhause',
    'Salle + maison',
    'Gym + hemma',
    'Gym + hjemme',
    'Gym + hjemme',
    'Gym + thuis',
    'Gimnasio + casa',
    'Palestra + casa'
  ],
  'New to training, or back after a break.': [
    'Neu im Training oder zurück nach einer Pause.',
    'Vous débutez ou reprenez après une pause.',
    'Ny på träning, eller tillbaka efter en paus.',
    'Ny på trening, eller tilbake etter en pause.',
    'Ny til træning, eller tilbage efter en pause.',
    'Nieuw met trainen, of terug na een pauze.',
    'Empiezas a entrenar o vuelves tras una pausa.',
    'Inizi ad allenarti o torni dopo una pausa.'
  ],
  'You have trained for 6 months or more.': [
    'Du trainierst seit mindestens 6 Monaten.',
    'Vous vous entraînez depuis 6 mois ou plus.',
    'Du har tränat i minst 6 månader.',
    'Du har trent i minst 6 måneder.',
    'Du har trænet i mindst 6 måneder.',
    'Je traint al 6 maanden of langer.',
    'Llevas 6 meses o más entrenando.',
    'Ti alleni da almeno 6 mesi.'
  ],
  'You have trained for years and recover well.': [
    'Du trainierst seit Jahren und erholst dich gut.',
    'Vous vous entraînez depuis des années et récupérez bien.',
    'Du har tränat i flera år och återhämtar dig bra.',
    'Du har trent i flere år og restituerer deg godt.',
    'Du har trænet i årevis og restituerer godt.',
    'Je traint al jaren en herstelt goed.',
    'Llevas años entrenando y te recuperas bien.',
    'Ti alleni da anni e recuperi bene.'
  ],
  '{count} days a week': [
    '{count} Tage pro Woche',
    '{count} jours par semaine',
    '{count} dagar i veckan',
    '{count} dager i uken',
    '{count} dage om ugen',
    '{count} dagen per week',
    '{count} días por semana',
    '{count} giorni a settimana'
  ],
  'Repeats every week': [
    'Jede Woche neu',
    'Chaque semaine',
    'Upprepas varje vecka',
    'Gjentas hver uke',
    'Gentages hver uge',
    'Elke week opnieuw',
    'Se repite cada semana',
    'Si ripete ogni settimana'
  ],
  'In your plan': [
    'In deinem Plan',
    'Dans votre programme',
    'I din plan',
    'I planen din',
    'I din plan',
    'In je plan',
    'En tu plan',
    'Nel tuo piano'
  ],
  'Gym equipment': [
    'Studiogeräte',
    'Matériel de salle',
    'Gymutrustning',
    'Gymutstyr',
    'Gymudstyr',
    'Gymapparatuur',
    'Equipo de gimnasio',
    'Attrezzi da palestra'
  ],
  'A resistance band': [
    'Ein Widerstandsband',
    'Une bande élastique',
    'Ett träningsband',
    'En treningsstrikk',
    'En træningselastik',
    'Een weerstandsband',
    'Una banda elástica',
    'Una banda elastica'
  ],
  'Dumbbells and a band': [
    'Kurzhanteln und ein Band',
    'Haltères et une bande élastique',
    'Hantlar och ett band',
    'Manualer og en strikk',
    'Håndvægte og en elastik',
    'Dumbbells en een band',
    'Mancuernas y una banda',
    'Manubri e una banda'
  ],
  'Dumbbells, a band and a pull-up bar': [
    'Kurzhanteln, ein Band und eine Klimmzugstange',
    'Haltères, une bande et une barre de traction',
    'Hantlar, ett band och en räckhävsstång',
    'Manualer, en strikk og en pull-up-stang',
    'Håndvægte, en elastik og en pull-up-stang',
    'Dumbbells, een band en een optrekstang',
    'Mancuernas, una banda y una barra de dominadas',
    'Manubri, una banda e una sbarra per trazioni'
  ],
  'Resistance band': [
    'Widerstandsband',
    'Bande élastique',
    'Träningsband',
    'Treningsstrikk',
    'Træningselastik',
    'Weerstandsband',
    'Banda elástica',
    'Banda elastica'
  ],
  'Push': [
    'Push',
    'Poussée',
    'Press',
    'Press',
    'Pres',
    'Push',
    'Empuje',
    'Spinta'
  ],
  'Pull': [
    'Pull',
    'Tirage',
    'Drag',
    'Drag',
    'Træk',
    'Pull',
    'Tirón',
    'Trazione'
  ],
  'Upper body': [
    'Oberkörper',
    'Haut du corps',
    'Överkropp',
    'Overkropp',
    'Overkrop',
    'Bovenlichaam',
    'Tren superior',
    'Parte superiore'
  ],
  'Lower body': [
    'Unterkörper',
    'Bas du corps',
    'Underkropp',
    'Underkropp',
    'Underkrop',
    'Onderlichaam',
    'Tren inferior',
    'Parte inferiore'
  ],
  'Full body A': [
    'Ganzkörper A',
    'Corps entier A',
    'Helkropp A',
    'Helkropp A',
    'Helkrop A',
    'Hele lichaam A',
    'Cuerpo completo A',
    'Corpo intero A'
  ],
  'Full body B': [
    'Ganzkörper B',
    'Corps entier B',
    'Helkropp B',
    'Helkropp B',
    'Helkrop B',
    'Hele lichaam B',
    'Cuerpo completo B',
    'Corpo intero B'
  ],
  'Light core': [
    'Leichtes Core-Training',
    'Gainage léger',
    'Lätt bålträning',
    'Lett kjernetrening',
    'Let coretræning',
    'Lichte core',
    'Core suave',
    'Core leggero'
  ],
  'Choose your training days': [
    'Wähle deine Trainingstage',
    'Choisissez vos jours',
    'Välj dina träningsdagar',
    'Velg treningsdagene dine',
    'Vælg dine træningsdage',
    'Kies je trainingsdagen',
    'Elige tus días de entrenamiento',
    'Scegli i giorni di allenamento'
  ],
  'Choose {count} days': [
    'Wähle {count} Tage',
    'Choisissez {count} jours',
    'Välj {count} dagar',
    'Velg {count} dager',
    'Vælg {count} dage',
    'Kies {count} dagen',
    'Elige {count} días',
    'Scegli {count} giorni'
  ],
  'Add to my plan': [
    'Zu meinem Plan hinzufügen',
    'Ajouter à mon programme',
    'Lägg till i min plan',
    'Legg til i planen min',
    'Føj til min plan',
    'Aan mijn plan toevoegen',
    'Añadir a mi plan',
    'Aggiungi al mio piano'
  ],
  'Remove from my plan': [
    'Aus meinem Plan entfernen',
    'Retirer de mon programme',
    'Ta bort från min plan',
    'Fjern fra planen min',
    'Fjern fra min plan',
    'Uit mijn plan verwijderen',
    'Quitar de mi plan',
    'Rimuovi dal mio piano'
  ],
  'Added. It repeats every week.': [
    'Hinzugefügt. Der Plan läuft jede Woche.',
    'Ajouté. Il se répète chaque semaine.',
    'Tillagd. Den upprepas varje vecka.',
    'Lagt til. Den gjentas hver uke.',
    'Tilføjet. Den gentages hver uge.',
    'Toegevoegd. Elke week opnieuw.',
    'Añadida. Se repite cada semana.',
    'Aggiunta. Si ripete ogni settimana.'
  ],
  'Guide removed.': [
    'Plan entfernt.',
    'Programme retiré.',
    'Guiden är borttagen.',
    'Guiden er fjernet.',
    'Guiden er fjernet.',
    'Gids verwijderd.',
    'Guía eliminada.',
    'Guida rimossa.'
  ],
  'Remove this guide?': [
    'Diesen Plan entfernen?',
    'Retirer ce programme ?',
    'Ta bort guiden?',
    'Fjerne guiden?',
    'Fjern guiden?',
    'Deze gids verwijderen?',
    '¿Quitar esta guía?',
    'Rimuovere questa guida?'
  ],
  'Its workouts ahead will be cleared. Finished workouts and XP stay.': [
    'Kommende Workouts werden entfernt. Fertige Workouts und XP bleiben.',
    'Les séances à venir seront supprimées. Séances terminées et XP restent.',
    'Kommande pass tas bort. Avslutade pass och XP finns kvar.',
    'Kommende økter fjernes. Fullførte økter og XP beholdes.',
    'Kommende træninger fjernes. Færdige træninger og XP bliver.',
    'Komende workouts vervallen. Voltooide workouts en XP blijven.',
    'Se borrarán los próximos entrenamientos. Los terminados y los XP se quedan.',
    'Gli allenamenti futuri saranno rimossi. Quelli finiti e gli XP restano.'
  ],
  'Replace your guide?': [
    'Deinen Plan ersetzen?',
    'Remplacer votre programme ?',
    'Byta guide?',
    'Bytte guide?',
    'Skift guide?',
    'Je gids vervangen?',
    '¿Cambiar tu guía?',
    'Sostituire la guida?'
  ],
  'Your week will follow this guide instead. Finished workouts and XP stay.': [
    'Deine Woche folgt dann diesem Plan. Fertige Workouts und XP bleiben.',
    'Votre semaine suivra ce programme. Séances terminées et XP restent.',
    'Din vecka följer den här guiden i stället. Avslutade pass och XP finns kvar.',
    'Uken din følger denne guiden i stedet. Fullførte økter og XP beholdes.',
    'Din uge følger denne guide i stedet. Færdige træninger og XP bliver.',
    'Je week volgt voortaan deze gids. Voltooide workouts en XP blijven.',
    'Tu semana seguirá esta guía. Los entrenamientos terminados y los XP se quedan.',
    'La settimana seguirà questa guida. Gli allenamenti finiti e gli XP restano.'
  ],
  'Replace': [
    'Ersetzen',
    'Remplacer',
    'Byt',
    'Bytt',
    'Skift',
    'Vervangen',
    'Cambiar',
    'Sostituisci'
  ],
  'When you reach the most reps on every set, make it a little harder next time.':
      [
    'Schaffst du in jedem Satz die höchste Wiederholungszahl, mach es nächstes Mal etwas schwerer.',
    'Quand vous atteignez le maximum de répétitions à chaque série, augmentez un peu la difficulté.',
    'När du når högsta antalet reps i varje set, gör det lite svårare nästa gång.',
    'Når du når flest reps i hvert sett, gjør det litt tyngre neste gang.',
    'Når du når flest reps i hvert sæt, så gør det lidt sværere næste gang.',
    'Haal je in elke set het hoogste aantal reps? Maak het de volgende keer iets zwaarder.',
    'Cuando llegues al máximo de repeticiones en cada serie, hazlo un poco más difícil.',
    'Quando raggiungi il massimo di ripetizioni in ogni serie, aumenta un po\' la difficoltà.'
  ],
  'This is a basic guide, the same for everyone. Want a plan made just for you?':
      [
    'Das ist ein einfacher Plan, für alle gleich. Willst du einen nur für dich?',
    'C\'est un programme de base, le même pour tous. Envie d\'un programme rien que pour vous ?',
    'Det här är en enkel guide, samma för alla. Vill du ha en plan gjord för dig?',
    'Dette er en enkel guide, lik for alle. Vil du ha en plan laget for deg?',
    'Det er en enkel guide, ens for alle. Vil du have en plan lavet til dig?',
    'Dit is een basisgids, voor iedereen gelijk. Wil je een plan speciaal voor jou?',
    'Es una guía básica, igual para todos. ¿Quieres un plan hecho para ti?',
    'È una guida base, uguale per tutti. Vuoi un piano fatto per te?'
  ],
  'Try Pro': [
    'Pro testen',
    'Essayer Pro',
    'Testa Pro',
    'Prøv Pro',
    'Prøv Pro',
    'Probeer Pro',
    'Probar Pro',
    'Prova Pro'
  ],
  'Could not load the guides. Check your connection.': [
    'Pläne konnten nicht geladen werden. Prüfe deine Verbindung.',
    'Impossible de charger les programmes. Vérifiez votre connexion.',
    'Guiderna kunde inte laddas. Kontrollera anslutningen.',
    'Kunne ikke laste guidene. Sjekk tilkoblingen.',
    'Guiderne kunne ikke hentes. Tjek din forbindelse.',
    'Gidsen laden lukt niet. Controleer je verbinding.',
    'No se pudieron cargar las guías. Revisa tu conexión.',
    'Impossibile caricare le guide. Controlla la connessione.'
  ],
};
String? guideTranslation(String locale, String source) {
  final index = guideCopyLocales.indexOf(locale);
  return index < 0 ? null : guideCopy[source]?[index];
}

// Copy for the free, ready-made workout guides.
const guideCopyLocales = ['de', 'fr', 'sv', 'no', 'da', 'nl', 'es', 'it'];
const guideCopy = <String, List<String>>{
  'Chest, back and legs': [
    'Brust, Rücken und Beine',
    'Pectoraux, dos et jambes',
    'Bröst, rygg och ben',
    'Bryst, rygg og bein',
    'Bryst, ryg og ben',
    'Borst, rug en benen',
    'Pecho, espalda y pierna',
    'Petto, schiena e gambe'
  ],
  'Chest, back and legs at home': [
    'Brust, Rücken, Beine zu Hause',
    'Pectoraux, dos, jambes à la maison',
    'Bröst, rygg och ben hemma',
    'Bryst, rygg og bein hjemme',
    'Bryst, ryg og ben hjemme',
    'Borst, rug en benen thuis',
    'Pecho, espalda y pierna en casa',
    'Petto, schiena e gambe a casa'
  ],
  'Chest, back, legs and shoulders': [
    'Brust, Rücken, Beine und Schultern',
    'Pectoraux, dos, jambes et épaules',
    'Bröst, rygg, ben och axlar',
    'Bryst, rygg, bein og skuldre',
    'Bryst, ryg, ben og skuldre',
    'Borst, rug, benen en schouders',
    'Pecho, espalda, pierna y hombros',
    'Petto, schiena, gambe e spalle'
  ],
  'Chest and biceps': [
    'Brust und Bizeps',
    'Pectoraux et biceps',
    'Bröst och biceps',
    'Bryst og biceps',
    'Bryst og biceps',
    'Borst en biceps',
    'Pecho y bíceps',
    'Petto e bicipiti'
  ],
  'Back and triceps': [
    'Rücken und Trizeps',
    'Dos et triceps',
    'Rygg och triceps',
    'Rygg og triceps',
    'Ryg og triceps',
    'Rug en triceps',
    'Espalda y tríceps',
    'Schiena e tricipiti'
  ],
  'Legs and shoulders': [
    'Beine und Schultern',
    'Jambes et épaules',
    'Ben och axlar',
    'Bein og skuldre',
    'Ben og skuldre',
    'Benen en schouders',
    'Pierna y hombros',
    'Gambe e spalle'
  ],
  'Shoulders and core': [
    'Schultern und Core',
    'Épaules et gainage',
    'Axlar och bål',
    'Skuldre og kjerne',
    'Skuldre og core',
    'Schouders en core',
    'Hombros y core',
    'Spalle e core'
  ],
  'Glutes and legs': [
    'Po und Beine',
    'Fessiers et jambes',
    'Säte och ben',
    'Sete og bein',
    'Baller og ben',
    'Billen en benen',
    'Glúteos y pierna',
    'Glutei e gambe'
  ],
  'Guided workouts': [
    'Geführte Workouts',
    'Entraînements guidés',
    'Guidade träningspass',
    'Guidede økter',
    'Guidede træninger',
    'Begeleide workouts',
    'Entrenamientos guiados',
    'Allenamenti guidati'
  ],
  'See all': [
    'Alle ansehen',
    'Tout voir',
    'Visa alla',
    'Se alle',
    'Se alle',
    'Alles bekijken',
    'Ver todo',
    'Vedi tutti'
  ],
  'Push, pull, legs, upper, lower': [
    'Push, Pull, Beine, Ober- und Unterkörper',
    'Push, pull, jambes, haut et bas du corps',
    'Press, drag, ben, över- och underkropp',
    'Press, trekk, bein, over- og underkropp',
    'Pres, træk, ben, over- og underkrop',
    'Push, pull, benen, boven- en onderlichaam',
    'Empuje, tirón, pierna, tren superior e inferior',
    'Spinta, tirata, gambe, parte alta e bassa'
  ],
  'Push, pull, legs twice': [
    'Zweimal Push, Pull, Beine',
    'Push, pull, jambes deux fois',
    'Press, drag, ben två gånger',
    'Press, trekk, bein to ganger',
    'Pres, træk, ben to gange',
    'Twee keer push, pull, benen',
    'Empuje, tirón y pierna dos veces',
    'Spinta, tirata, gambe due volte'
  ],
  'Push, pull, legs and core': [
    'Push, Pull, Beine und Core',
    'Push, pull, jambes et gainage',
    'Press, drag, ben och bål',
    'Press, trekk, bein og kjerne',
    'Pres, træk, ben og core',
    'Push, pull, benen en core',
    'Empuje, tirón, pierna y core',
    'Spinta, tirata, gambe e core'
  ],
  'Pick your {count} days': [
    'Wähle deine {count} Tage',
    'Choisissez vos {count} jours',
    'Välj dina {count} dagar',
    'Velg dine {count} dager',
    'Vælg dine {count} dage',
    'Kies je {count} dagen',
    'Elige tus {count} días',
    'Scegli i tuoi {count} giorni'
  ],
  'Leave a rest day between them if you can.': [
    'Lass wenn möglich einen Ruhetag dazwischen.',
    'Laissez un jour de repos entre eux si possible.',
    'Lägg en vilodag emellan om du kan.',
    'Legg en hviledag imellom om du kan.',
    'Læg en hviledag imellem, hvis du kan.',
    'Houd er als het kan een rustdag tussen.',
    'Deja un día de descanso entre ellos si puedes.',
    'Se puoi, lascia un giorno di riposo in mezzo.'
  ],
  'You rest on the other days.': [
    'An den anderen Tagen ruhst du dich aus.',
    'Vous vous reposez les autres jours.',
    'Du vilar de andra dagarna.',
    'Du hviler de andre dagene.',
    'Du hviler de andre dage.',
    'Op de andere dagen rust je.',
    'Descansas los demás días.',
    'Negli altri giorni riposi.'
  ],
  'Start this guide': [
    'Diesen Plan starten',
    'Commencer ce programme',
    'Starta den här guiden',
    'Start denne guiden',
    'Start denne guide',
    'Start deze gids',
    'Empezar esta guía',
    'Inizia questa guida'
  ],
  'Repeats every week. Remove it any time.': [
    'Wiederholt sich jede Woche. Du kannst ihn jederzeit entfernen.',
    'Se répète chaque semaine. Retirez-le à tout moment.',
    'Upprepas varje vecka. Ta bort den när du vill.',
    'Gjentas hver uke. Fjern den når du vil.',
    'Gentages hver uge. Fjern den, når du vil.',
    'Herhaalt elke week. Je kunt hem altijd verwijderen.',
    'Se repite cada semana. Quítala cuando quieras.',
    'Si ripete ogni settimana. Rimuovila quando vuoi.'
  ],
  'These are the same for everyone. Want a plan made just for you?': [
    'Diese Pläne sind für alle gleich. Möchtest du einen nur für dich?',
    'Ils sont identiques pour tous. Envie d’un programme rien que pour vous ?',
    'De här är likadana för alla. Vill du ha ett program bara för dig?',
    'Disse er like for alle. Vil du ha en plan laget bare for deg?',
    'De er ens for alle. Vil du have en plan lavet kun til dig?',
    'Deze zijn voor iedereen hetzelfde. Wil je een schema speciaal voor jou?',
    'Son iguales para todos. ¿Quieres un plan hecho solo para ti?',
    'Sono uguali per tutti. Vuoi un piano fatto solo per te?'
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
  'Gym and home': [
    'Studio und Zuhause',
    'Salle et maison',
    'Gym och hemma',
    'Gym og hjemme',
    'Gym og hjemme',
    'Gym en thuis',
    'Gimnasio y casa',
    'Palestra e casa'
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

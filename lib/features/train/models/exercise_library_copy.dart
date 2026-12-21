import 'package:flutter/widgets.dart';
import '../../../core/localization/fitness_copy.dart';

const _locales = ['de', 'fr', 'sv', 'no', 'da', 'nl', 'es', 'it'];
const _copy = <String, List<String>>{
  'Equipment': ['Ausrüstung', 'Équipement', 'Utrustning', 'Utstyr', 'Udstyr', 'Materiaal', 'Equipo', 'Attrezzatura'],
  'Level': ['Niveau', 'Niveau', 'Nivå', 'Nivå', 'Niveau', 'Niveau', 'Nivel', 'Livello'],
  'All levels': ['Alle Niveaus', 'Tous niveaux', 'Alla nivåer', 'Alle nivåer', 'Alle niveauer', 'Alle niveaus', 'Todos los niveles', 'Tutti i livelli'],
  'Exercises': ['Übungen', 'Exercices', 'Övningar', 'Øvelser', 'Øvelser', 'Oefeningen', 'Ejercicios', 'Esercizi'],
  'Muscle groups': ['Muskelgruppen', 'Groupes musculaires', 'Muskelgrupper', 'Muskelgrupper', 'Muskelgrupper', 'Spiergroepen', 'Grupos musculares', 'Gruppi muscolari'],
  'Recent': ['Zuletzt', 'Récents', 'Senaste', 'Nylig', 'Seneste', 'Recent', 'Recientes', 'Recenti'],
  'All exercises': ['Alle Übungen', 'Tous les exercices', 'Alla övningar', 'Alle øvelser', 'Alle øvelser', 'Alle oefeningen', 'Todos los ejercicios', 'Tutti gli esercizi'],
  '{count} exercises': ['{count} Übungen', '{count} exercices', '{count} övningar', '{count} øvelser', '{count} øvelser', '{count} oefeningen', '{count} ejercicios', '{count} esercizi'],
  'Create custom exercise': ['Eigene Übung erstellen', 'Créer un exercice', 'Skapa egen övning', 'Lag egen øvelse', 'Opret egen øvelse', 'Eigen oefening maken', 'Crear ejercicio propio', 'Crea esercizio'],
  'Adding…': ['Wird hinzugefügt…', 'Ajout…', 'Lägger till…', 'Legger til…', 'Tilføjer…', 'Toevoegen…', 'Añadiendo…', 'Aggiunta…'],
  'Adding {index} of {count}…': ['{index} von {count} wird hinzugefügt…', 'Ajout {index} sur {count}…', 'Lägger till {index} av {count}…', 'Legger til {index} av {count}…', 'Tilføjer {index} af {count}…', '{index} van {count} toevoegen…', 'Añadiendo {index} de {count}…', 'Aggiunta {index} di {count}…'],
  '{count} exercises added to today': ['{count} Übungen zu heute hinzugefügt', '{count} exercices ajoutés à aujourd’hui', '{count} övningar tillagda idag', '{count} øvelser lagt til i dag', '{count} øvelser tilføjet i dag', '{count} oefeningen toegevoegd aan vandaag', '{count} ejercicios añadidos a hoy', '{count} esercizi aggiunti a oggi'],
  'The server is taking too long. Check your connection and try again.': ['Der Server braucht zu lange. Prüfe deine Verbindung und versuche es erneut.', 'Le serveur met trop de temps. Vérifie ta connexion et réessaie.', 'Servern tar för lång tid. Kontrollera anslutningen och försök igen.', 'Serveren bruker for lang tid. Sjekk tilkoblingen og prøv igjen.', 'Serveren er for længe om det. Tjek forbindelsen og prøv igen.', 'De server doet er te lang over. Controleer je verbinding en probeer opnieuw.', 'El servidor tarda demasiado. Revisa tu conexión e inténtalo de nuevo.', 'Il server impiega troppo. Controlla la connessione e riprova.'],
  'All': ['Alle', 'Tout', 'Alla', 'Alle', 'Alle', 'Alles', 'Todo', 'Tutti'],
  'Chest': ['Brust', 'Pectoraux', 'Bröst', 'Bryst', 'Bryst', 'Borst', 'Pecho', 'Petto'],
  'Back': ['Rücken', 'Dos', 'Rygg', 'Rygg', 'Ryg', 'Rug', 'Espalda', 'Schiena'],
  'Lats': ['Latissimus', 'Dorsaux', 'Lats', 'Lats', 'Lats', 'Lats', 'Dorsales', 'Dorsali'],
  'Shoulders': ['Schultern', 'Épaules', 'Axlar', 'Skuldre', 'Skuldre', 'Schouders', 'Hombros', 'Spalle'],
  'Biceps': ['Bizeps', 'Biceps', 'Biceps', 'Biceps', 'Biceps', 'Biceps', 'Bíceps', 'Bicipiti'],
  'Triceps': ['Trizeps', 'Triceps', 'Triceps', 'Triceps', 'Triceps', 'Triceps', 'Tríceps', 'Tricipiti'],
  'Forearms': ['Unterarme', 'Avant-bras', 'Underarmar', 'Underarmer', 'Underarme', 'Onderarmen', 'Antebrazos', 'Avambracci'],
  'Abs': ['Bauch', 'Abdos', 'Mage', 'Mage', 'Mave', 'Buik', 'Abdomen', 'Addominali'],
  'Quads': ['Quadrizeps', 'Quadriceps', 'Quadriceps', 'Quadriceps', 'Quadriceps', 'Quadriceps', 'Cuádriceps', 'Quadricipiti'],
  'Hamstrings': ['Beinbeuger', 'Ischios', 'Hamstrings', 'Hamstrings', 'Hamstrings', 'Hamstrings', 'Isquiotibiales', 'Femorali'],
  'Glutes': ['Gesäß', 'Fessiers', 'Säte', 'Sete', 'Balder', 'Bilspieren', 'Glúteos', 'Glutei'],
  'Calves': ['Waden', 'Mollets', 'Vader', 'Legger', 'Lægge', 'Kuiten', 'Gemelos', 'Polpacci'],
  'Barbell': ['Langhantel', 'Barre', 'Skivstång', 'Vektstang', 'Vægtstang', 'Halter', 'Barra', 'Bilanciere'],
  'Dumbbell': ['Kurzhantel', 'Haltère', 'Hantel', 'Manual', 'Håndvægt', 'Dumbbell', 'Mancuerna', 'Manubrio'],
  'Machine': ['Maschine', 'Machine', 'Maskin', 'Maskin', 'Maskine', 'Machine', 'Máquina', 'Macchina'],
  'Cable': ['Kabel', 'Poulie', 'Kabel', 'Kabel', 'Kabel', 'Kabel', 'Polea', 'Cavi'],
  'Bodyweight': ['Körpergewicht', 'Poids du corps', 'Kroppsvikt', 'Kroppsvekt', 'Kropsvægt', 'Lichaamsgewicht', 'Peso corporal', 'Corpo libero'],
  'Band': ['Band', 'Élastique', 'Band', 'Strikk', 'Elastik', 'Band', 'Banda', 'Elastico'],
  'Kettlebell': ['Kettlebell', 'Kettlebell', 'Kettlebell', 'Kettlebell', 'Kettlebell', 'Kettlebell', 'Pesa rusa', 'Kettlebell'],
  'Difficulty': [
    'Niveau',
    'Niveau',
    'Nivå',
    'Nivå',
    'Niveau',
    'Niveau',
    'Nivel',
    'Livello'
  ],
  'Beginner': [
    'Anfänger',
    'Débutant',
    'Nybörjare',
    'Nybegynner',
    'Begynder',
    'Beginner',
    'Principiante',
    'Principiante'
  ],
  'Intermediate': [
    'Mittelstufe',
    'Intermédiaire',
    'Medel',
    'Middels',
    'Øvet',
    'Gemiddeld',
    'Intermedio',
    'Intermedio'
  ],
  'Advanced': [
    'Fortgeschritten',
    'Avancé',
    'Avancerad',
    'Avansert',
    'Avanceret',
    'Gevorderd',
    'Avanzado',
    'Avanzato'
  ],
  'Add {count} exercise': [
    '{count} Übung hinzufügen',
    'Ajouter {count} exercice',
    'Lägg till {count} övning',
    'Legg til {count} øvelse',
    'Tilføj {count} øvelse',
    '{count} oefening toevoegen',
    'Añadir {count} ejercicio',
    'Aggiungi {count} esercizio'
  ],
  'Add {count} exercises': [
    '{count} Übungen hinzufügen',
    'Ajouter {count} exercices',
    'Lägg till {count} övningar',
    'Legg til {count} øvelser',
    'Tilføj {count} øvelser',
    '{count} oefeningen toevoegen',
    'Añadir {count} ejercicios',
    'Aggiungi {count} esercizi'
  ],
  'Search exercises': [
    'Übungen suchen',
    'Rechercher un exercice',
    'Sök övningar',
    'Søk etter øvelser',
    'Søg øvelser',
    'Zoek oefeningen',
    'Buscar ejercicios',
    'Cerca esercizi'
  ],
  'All muscles': [
    'Alle Muskeln',
    'Tous les muscles',
    'Alla muskler',
    'Alle muskler',
    'Alle muskler',
    'Alle spieren',
    'Todos los músculos',
    'Tutti i muscoli'
  ],
  'Any equipment': [
    'Alle Geräte',
    'Tout équipement',
    'All utrustning',
    'Alt utstyr',
    'Alt udstyr',
    'Alle apparatuur',
    'Cualquier equipo',
    'Qualsiasi attrezzo'
  ],
  'Muscle group': [
    'Muskelgruppe',
    'Groupe musculaire',
    'Muskelgrupp',
    'Muskelgruppe',
    'Muskelgruppe',
    'Spiergroep',
    'Grupo muscular',
    'Gruppo muscolare'
  ],
  'Profile': [
    'Profil',
    'Profil',
    'Profil',
    'Profil',
    'Profil',
    'Profiel',
    'Perfil',
    'Profilo'
  ],
  'New': ['Neu', 'Nouveau', 'Ny', 'Ny', 'Ny', 'Nieuw', 'Nuevo', 'Nuovo'],
  'Select exercise': [
    'Übung auswählen',
    'Choisir cet exercice',
    'Välj övning',
    'Velg øvelse',
    'Vælg øvelse',
    'Selecteer oefening',
    'Seleccionar ejercicio',
    'Seleziona esercizio'
  ],
  'Deselect exercise': [
    'Übung abwählen',
    'Désélectionner',
    'Avmarkera övning',
    'Fjern øvelsesvalg',
    'Fravælg øvelse',
    'Deselecteer oefening',
    'Deseleccionar ejercicio',
    'Deseleziona esercizio'
  ],
  'Preview exercise': [
    'Übung ansehen',
    'Voir l’exercice',
    'Visa övning',
    'Se øvelse',
    'Se øvelse',
    'Bekijk oefening',
    'Ver ejercicio',
    'Vedi esercizio'
  ],
  'Select exercises': [
    'Übungen auswählen',
    'Choisir des exercices',
    'Välj övningar',
    'Velg øvelser',
    'Vælg øvelser',
    'Selecteer oefeningen',
    'Selecciona ejercicios',
    'Seleziona esercizi'
  ],
  'Select an exercise': [
    'Eine Übung auswählen',
    'Choisir un exercice',
    'Välj en övning',
    'Velg en øvelse',
    'Vælg en øvelse',
    'Selecteer een oefening',
    'Selecciona un ejercicio',
    'Seleziona un esercizio'
  ],
  'Could not load more exercises.': [
    'Weitere Übungen konnten nicht geladen werden.',
    'Impossible de charger la suite.',
    'Kunde inte läsa in fler övningar.',
    'Kunne ikke laste flere øvelser.',
    'Kunne ikke indlæse flere øvelser.',
    'Meer oefeningen laden is mislukt.',
    'No se pudieron cargar más ejercicios.',
    'Impossibile caricare altri esercizi.'
  ],
  'Some exercises could not be added. Try again.': [
    'Einige Übungen konnten nicht hinzugefügt werden. Versuche es erneut.',
    'Certains exercices n’ont pas été ajoutés. Réessayez.',
    'Vissa övningar kunde inte läggas till. Försök igen.',
    'Noen øvelser kunne ikke legges til. Prøv igjen.',
    'Nogle øvelser kunne ikke tilføjes. Prøv igen.',
    'Sommige oefeningen zijn niet toegevoegd. Probeer opnieuw.',
    'No se pudieron añadir algunos ejercicios. Inténtalo de nuevo.',
    'Alcuni esercizi non sono stati aggiunti. Riprova.'
  ],
  "Find your next movement": [
    "Finde deine nächste Übung",
    "Trouvez votre prochain exercice",
    "Hitta din nästa övning",
    "Finn din neste øvelse",
    "Find din næste øvelse",
    "Vind je volgende oefening",
    "Encuentra tu próximo ejercicio",
    "Trova il tuo prossimo esercizio"
  ],
  "Filters": [
    "Filter",
    "Filtres",
    "Filter",
    "Filtre",
    "Filtre",
    "Filters",
    "Filtros",
    "Filtri"
  ],
  "Demonstration": [
    "Demonstration",
    "Démonstration",
    "Demonstration",
    "Demonstrasjon",
    "Demonstration",
    "Demonstratie",
    "Demostración",
    "Dimostrazione"
  ],
  "Male": ["Männlich", "Homme", "Man", "Mann", "Mand", "Man", "Hombre", "Uomo"],
  "Female": [
    "Weiblich",
    "Femme",
    "Kvinna",
    "Kvinne",
    "Kvinde",
    "Vrouw",
    "Mujer",
    "Donna"
  ],
};

String exerciseLibraryText(BuildContext context, String text,
    {Map<String, Object> values = const {}}) {
  final index = _locales.indexOf(Localizations.localeOf(context).languageCode);
  final translated = _copy[text];
  var label = index >= 0 && translated != null
      ? translated[index]
      : fitnessText(context, text, values: values);
  for (final entry in values.entries) {
    label = label.replaceAll('{${entry.key}}', entry.value.toString());
  }
  return label;
}

// Reminders and creator code copy. It never says what a code is worth: only
// the store shows prices.
const creatorCodeCopyLocales = ['de', 'fr', 'sv', 'no', 'da', 'nl', 'es', 'it'];
const creatorCodeCopy = <String, List<String>>{
  'Get a reminder on training days': [
    'Erinnerung an Trainingstagen',
    'Un rappel les jours d’entraînement',
    'Få en påminnelse på träningsdagar',
    'Få en påminnelse på treningsdager',
    'Få en påmindelse på træningsdage',
    'Een herinnering op trainingsdagen',
    'Un recordatorio los días de entreno',
    'Un promemoria nei giorni di allenamento'
  ],
  'I can tell you when a workout is waiting. You can change this any time in Settings':
      [
    'Ich sage dir Bescheid, wenn ein Workout ansteht. In den Einstellungen kannst du das jederzeit ändern',
    'Je peux vous prévenir quand une séance vous attend. Vous pouvez changer cela à tout moment dans les réglages',
    'Jag kan säga till när ett pass väntar. Du kan ändra detta när som helst i inställningarna',
    'Jeg kan si fra når en økt venter. Du kan endre dette når som helst i innstillingene',
    'Jeg kan sige til, når en træning venter. Du kan altid ændre det i indstillingerne',
    'Ik laat je weten wanneer er een workout klaarstaat. Je kunt dit altijd wijzigen in Instellingen',
    'Puedo avisarte cuando te espere un entrenamiento. Puedes cambiarlo cuando quieras en Ajustes',
    'Posso avvisarti quando ti aspetta un allenamento. Puoi cambiarlo quando vuoi nelle Impostazioni'
  ],
  'Open your scheduled workout when you’re ready.': [
    'Öffne dein geplantes Workout, wenn du bereit bist.',
    'Ouvrez votre séance prévue quand vous êtes prêt.',
    'Öppna ditt planerade pass när du är redo.',
    'Åpne den planlagte økten når du er klar.',
    'Åbn din planlagte træning, når du er klar.',
    'Open je geplande workout wanneer je klaar bent.',
    'Abre tu entrenamiento programado cuando quieras.',
    'Apri l’allenamento in programma quando vuoi.'
  ],
  'Could not turn on reminders. You can do it any time in Settings.': [
    'Erinnerungen konnten nicht aktiviert werden. Das geht jederzeit in den Einstellungen.',
    'Impossible d’activer les rappels. Vous pouvez le faire à tout moment dans les réglages.',
    'Påminnelser kunde inte aktiveras. Du kan göra det när som helst i inställningarna.',
    'Kunne ikke slå på påminnelser. Du kan gjøre det når som helst i innstillingene.',
    'Påmindelser kunne ikke slås til. Du kan altid gøre det i indstillingerne.',
    'Herinneringen inschakelen lukt niet. Je kunt het altijd doen in Instellingen.',
    'No se pudieron activar los recordatorios. Puedes hacerlo cuando quieras en Ajustes.',
    'Impossibile attivare i promemoria. Puoi farlo quando vuoi nelle Impostazioni.'
  ],
  'Have a creator code?': [
    'Hast du einen Creator-Code?',
    'Vous avez un code créateur ?',
    'Har du en kreatörskod?',
    'Har du en skaperkode?',
    'Har du en creator-kode?',
    'Heb je een creatorcode?',
    '¿Tienes un código de creador?',
    'Hai un codice creator?'
  ],
  'Save it now and use it when you get Setcraft Pro': [
    'Speichere ihn jetzt und nutze ihn, wenn du dir Setcraft Pro holst',
    'Enregistrez-le maintenant et utilisez-le quand vous passerez à Setcraft Pro',
    'Spara den nu och använd den när du skaffar Setcraft Pro',
    'Lagre den nå og bruk den når du skaffer deg Setcraft Pro',
    'Gem den nu, og brug den, når du får Setcraft Pro',
    'Bewaar hem nu en gebruik hem als je Setcraft Pro neemt',
    'Guárdalo ahora y úsalo cuando te pases a Setcraft Pro',
    'Salvalo ora e usalo quando passi a Setcraft Pro'
  ],
  'Creator code': [
    'Creator-Code',
    'Code créateur',
    'Kreatörskod',
    'Skaperkode',
    'Creator-kode',
    'Creatorcode',
    'Código de creador',
    'Codice creator'
  ],
  'No code? No worries. You can add one any time in Settings and use it when you get Setcraft Pro.':
      [
    'Kein Code? Kein Problem. Du kannst jederzeit in den Einstellungen einen hinzufügen und ihn nutzen, wenn du dir Setcraft Pro holst.',
    'Pas de code ? Pas de souci. Vous pouvez en ajouter un à tout moment dans les réglages et l’utiliser quand vous passerez à Setcraft Pro.',
    'Ingen kod? Ingen fara. Du kan lägga till en när som helst i inställningarna och använda den när du skaffar Setcraft Pro.',
    'Ingen kode? Ingen fare. Du kan legge til en når som helst i innstillingene og bruke den når du skaffer deg Setcraft Pro.',
    'Ingen kode? Bare rolig. Du kan altid tilføje en i indstillingerne og bruge den, når du får Setcraft Pro.',
    'Geen code? Geen zorgen. Je kunt er altijd een toevoegen in Instellingen en gebruiken als je Setcraft Pro neemt.',
    '¿Sin código? No te preocupes. Puedes añadir uno cuando quieras en Ajustes y usarlo cuando te pases a Setcraft Pro.',
    'Nessun codice? Nessun problema. Puoi aggiungerne uno quando vuoi nelle Impostazioni e usarlo quando passi a Setcraft Pro.'
  ],
  'Save code': [
    'Code speichern',
    'Enregistrer le code',
    'Spara kod',
    'Lagre kode',
    'Gem kode',
    'Code opslaan',
    'Guardar código',
    'Salva codice'
  ],
  'I don’t have one': [
    'Ich habe keinen',
    'Je n’en ai pas',
    'Jag har ingen',
    'Jeg har ingen',
    'Jeg har ikke en',
    'Ik heb er geen',
    'No tengo ninguno',
    'Non ce l’ho'
  ],
  'Your code is saved': [
    'Dein Code ist gespeichert',
    'Votre code est enregistré',
    'Din kod är sparad',
    'Koden din er lagret',
    'Din kode er gemt',
    'Je code is opgeslagen',
    'Tu código está guardado',
    'Il tuo codice è salvato'
  ],
  'It is ready when you go Pro': [
    'Er ist bereit, wenn du auf Pro umsteigst',
    'Il vous attend pour votre passage à Pro',
    'Den är redo när du går över till Pro',
    'Den er klar når du går over til Pro',
    'Den er klar, når du går Pro',
    'Hij staat klaar als je Pro neemt',
    'Estará listo cuando te pases a Pro',
    'È pronto per quando passi a Pro'
  ],
  'You can find it in Settings.': [
    'Du findest ihn in den Einstellungen.',
    'Vous le trouverez dans les réglages.',
    'Du hittar den i inställningarna.',
    'Du finner den i innstillingene.',
    'Du finder den i indstillingerne.',
    'Je vindt hem in Instellingen.',
    'Lo encontrarás en Ajustes.',
    'Lo trovi nelle Impostazioni.'
  ],
  'Got a code from a creator? Save it here and use it when you get Setcraft Pro.':
      [
    'Hast du einen Code von einem Creator? Speichere ihn hier und nutze ihn, wenn du dir Setcraft Pro holst.',
    'Un créateur vous a donné un code ? Enregistrez-le ici et utilisez-le quand vous passerez à Setcraft Pro.',
    'Har du fått en kod av en kreatör? Spara den här och använd den när du skaffar Setcraft Pro.',
    'Har du fått en kode av en skaper? Lagre den her og bruk den når du skaffer deg Setcraft Pro.',
    'Har du fået en kode af en creator? Gem den her, og brug den, når du får Setcraft Pro.',
    'Heb je een code van een creator? Bewaar hem hier en gebruik hem als je Setcraft Pro neemt.',
    '¿Un creador te dio un código? Guárdalo aquí y úsalo cuando te pases a Setcraft Pro.',
    'Un creator ti ha dato un codice? Salvalo qui e usalo quando passi a Setcraft Pro.'
  ],
  '{code} is ready when you go Pro.': [
    '{code} ist bereit, wenn du auf Pro umsteigst.',
    '{code} vous attend pour votre passage à Pro.',
    '{code} är redo när du går över till Pro.',
    '{code} er klar når du går over til Pro.',
    '{code} er klar, når du går Pro.',
    '{code} staat klaar als je Pro neemt.',
    '{code} estará listo cuando te pases a Pro.',
    '{code} è pronto per quando passi a Pro.'
  ],
  'Remove code': [
    'Code entfernen',
    'Supprimer le code',
    'Ta bort kod',
    'Fjern kode',
    'Fjern kode',
    'Code verwijderen',
    'Eliminar código',
    'Rimuovi codice'
  ],
  'Code {code} saved': [
    'Code {code} gespeichert',
    'Code {code} enregistré',
    'Koden {code} är sparad',
    'Koden {code} er lagret',
    'Koden {code} er gemt',
    'Code {code} opgeslagen',
    'Código {code} guardado',
    'Codice {code} salvato'
  ],
  'Use {code}': [
    '{code} nutzen',
    'Utiliser {code}',
    'Använd {code}',
    'Bruk {code}',
    'Brug {code}',
    '{code} gebruiken',
    'Usar {code}',
    'Usa {code}'
  ],
  'This code can’t be used right now. You can add another one.': [
    'Dieser Code kann gerade nicht genutzt werden. Du kannst einen anderen hinzufügen.',
    'Ce code n’est pas utilisable pour le moment. Vous pouvez en ajouter un autre.',
    'Koden kan inte användas just nu. Du kan lägga till en annan.',
    'Koden kan ikke brukes akkurat nå. Du kan legge til en annen.',
    'Koden kan ikke bruges lige nu. Du kan tilføje en anden.',
    'Deze code kan nu niet worden gebruikt. Je kunt een andere toevoegen.',
    'Este código no se puede usar ahora. Puedes añadir otro.',
    'Questo codice non è utilizzabile al momento. Puoi aggiungerne un altro.'
  ],
  // Answers from the server.
  'We can’t find that code. Check the spelling.': [
    'Wir finden diesen Code nicht. Prüfe die Schreibweise.',
    'Nous ne trouvons pas ce code. Vérifiez l’orthographe.',
    'Vi hittar inte koden. Kontrollera stavningen.',
    'Vi finner ikke koden. Sjekk skrivemåten.',
    'Vi kan ikke finde koden. Tjek stavningen.',
    'We kunnen deze code niet vinden. Controleer de spelling.',
    'No encontramos ese código. Revisa cómo está escrito.',
    'Non troviamo questo codice. Controlla come è scritto.'
  ],
  'This code can’t be used right now.': [
    'Dieser Code kann gerade nicht genutzt werden.',
    'Ce code n’est pas utilisable pour le moment.',
    'Koden kan inte användas just nu.',
    'Koden kan ikke brukes akkurat nå.',
    'Koden kan ikke bruges lige nu.',
    'Deze code kan nu niet worden gebruikt.',
    'Este código no se puede usar ahora.',
    'Questo codice non è utilizzabile al momento.'
  ],
  'You can’t use your own creator code.': [
    'Du kannst deinen eigenen Creator-Code nicht nutzen.',
    'Vous ne pouvez pas utiliser votre propre code créateur.',
    'Du kan inte använda din egen kreatörskod.',
    'Du kan ikke bruke din egen skaperkode.',
    'Du kan ikke bruge din egen creator-kode.',
    'Je kunt je eigen creatorcode niet gebruiken.',
    'No puedes usar tu propio código de creador.',
    'Non puoi usare il tuo codice creator.'
  ],
  'Creator codes can be added before your first subscription.': [
    'Creator-Codes können nur vor deinem ersten Abo hinzugefügt werden.',
    'Un code créateur s’ajoute avant votre premier abonnement.',
    'Kreatörskoder kan läggas till före din första prenumeration.',
    'Skaperkoder kan legges til før ditt første abonnement.',
    'Creator-koder kan tilføjes før dit første abonnement.',
    'Creatorcodes kun je toevoegen vóór je eerste abonnement.',
    'Los códigos de creador se añaden antes de tu primera suscripción.',
    'I codici creator si aggiungono prima del primo abbonamento.'
  ],
  'Could not save your code. Check your connection and try again.': [
    'Dein Code konnte nicht gespeichert werden. Prüfe deine Verbindung und versuche es erneut.',
    'Impossible d’enregistrer votre code. Vérifiez votre connexion et réessayez.',
    'Koden kunde inte sparas. Kontrollera anslutningen och försök igen.',
    'Kunne ikke lagre koden. Sjekk tilkoblingen og prøv igjen.',
    'Koden kunne ikke gemmes. Tjek din forbindelse, og prøv igen.',
    'Je code opslaan lukt niet. Controleer je verbinding en probeer het opnieuw.',
    'No se pudo guardar tu código. Revisa tu conexión e inténtalo de nuevo.',
    'Impossibile salvare il codice. Controlla la connessione e riprova.'
  ],
};
String? creatorCodeTranslation(String locale, String source) {
  final index = creatorCodeCopyLocales.indexOf(locale);
  return index < 0 ? null : creatorCodeCopy[source]?[index];
}

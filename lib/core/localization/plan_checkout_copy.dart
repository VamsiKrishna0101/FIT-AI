const _locales = ['de', 'fr', 'sv', 'no', 'da', 'nl', 'es', 'it'];
const _copy = <String, List<String>>{
  "Please sign in again": ["Bitte melde dich erneut an", "Veuillez vous reconnecter", "Logga in igen", "Logg inn på nytt", "Log ind igen", "Log opnieuw in", "Vuelve a iniciar sesión", "Accedi di nuovo"],
  "Your session has ended. Sign in to pick up where you left off.": ["Deine Sitzung ist abgelaufen. Melde dich an, um dort weiterzumachen, wo du aufgehört hast.", "Votre session a expiré. Connectez-vous pour reprendre là où vous vous êtes arrêté.", "Din session har avslutats. Logga in för att fortsätta där du slutade.", "Økten din er avsluttet. Logg inn for å fortsette der du slapp.", "Din session er udløbet. Log ind for at fortsætte, hvor du slap.", "Je sessie is verlopen. Log in om verder te gaan waar je was gebleven.", "Tu sesión ha terminado. Inicia sesión para continuar donde lo dejaste.", "La tua sessione è scaduta. Accedi per riprendere da dove avevi lasciato."],
  "Could not load your profile": ["Dein Profil konnte nicht geladen werden", "Impossible de charger votre profil", "Det gick inte att läsa in din profil", "Kunne ikke laste inn profilen din", "Din profil kunne ikke indlæses", "Je profiel kon niet worden geladen", "No se pudo cargar tu perfil", "Impossibile caricare il tuo profilo"],
  "Could not reach Setcraft. Check your connection and try again.": ["Setcraft ist nicht erreichbar. Prüfe deine Verbindung und versuche es erneut.", "Impossible de joindre Setcraft. Vérifiez votre connexion et réessayez.", "Det gick inte att nå Setcraft. Kontrollera anslutningen och försök igen.", "Får ikke kontakt med Setcraft. Sjekk tilkoblingen og prøv igjen.", "Kan ikke få forbindelse til Setcraft. Tjek din forbindelse, og prøv igen.", "Setcraft is niet bereikbaar. Controleer je verbinding en probeer het opnieuw.", "No se pudo conectar con Setcraft. Revisa tu conexión e inténtalo de nuevo.", "Impossibile raggiungere Setcraft. Controlla la connessione e riprova."],
  "Please try again in a moment.": ["Bitte versuche es gleich noch einmal.", "Veuillez réessayer dans un instant.", "Försök igen om en stund.", "Prøv igjen om litt.", "Prøv igen om lidt.", "Probeer het zo meteen opnieuw.", "Inténtalo de nuevo en un momento.", "Riprova tra un momento."],
  "Sign in again": ["Erneut anmelden", "Se reconnecter", "Logga in igen", "Logg inn på nytt", "Log ind igen", "Opnieuw inloggen", "Volver a iniciar sesión", "Accedi di nuovo"],
  "Current plan": ["Aktueller Plan", "Formule actuelle", "Nuvarande plan", "Nåværende plan", "Nuværende plan", "Huidig plan", "Plan actual", "Piano attuale"],
  "Membership plans": ["Mitgliedschaftspläne", "Formules d’abonnement", "Medlemskapsplaner", "Medlemskapsplaner", "Medlemskabsplaner", "Lidmaatschapsplannen", "Planes de suscripción", "Piani di abbonamento"],
  "Manage subscription": ["Abo verwalten", "Gérer l’abonnement", "Hantera prenumeration", "Administrer abonnement", "Administrer abonnement", "Abonnement beheren", "Gestionar suscripción", "Gestisci abbonamento"],
  "Opening subscription settings": ["Abo-Einstellungen werden geöffnet", "Ouverture des réglages d’abonnement", "Öppnar prenumerationsinställningar", "Åpner abonnementsinnstillinger", "Åbner abonnementsindstillinger", "Abonnementsinstellingen openen", "Abriendo ajustes de suscripción", "Apertura impostazioni abbonamento"],
  "12 months of training plans, workouts, nutrition tracking and body scans · {price}/month, billed yearly": ["12 Monate Trainingspläne, Workouts, Ernährungstracking und Körperscans · {price}/Monat, jährlich abgerechnet", "12 mois de programmes d’entraînement, séances, suivi nutritionnel et scans corporels · {price}/mois, facturé annuellement", "12 månader med träningsprogram, pass, kostspårning och kroppsskanningar · {price}/månad, faktureras årsvis", "12 måneder med treningsplaner, økter, kostholdssporing og kroppsskanninger · {price}/måned, faktureres årlig", "12 måneder med træningsplaner, træningspas, kostsporing og kropsscanninger · {price}/måned, faktureres årligt", "12 maanden trainingsschema’s, workouts, voedingstracking en lichaamsscans · {price}/maand, jaarlijks gefactureerd", "12 meses de planes de entrenamiento, entrenamientos, seguimiento nutricional y escaneos corporales · {price}/mes, facturado anualmente", "12 mesi di piani di allenamento, workout, monitoraggio alimentare e scansioni corporee · {price}/mese, fatturato annualmente"],
  "1 month of training plans, workouts, nutrition tracking and body scans · billed monthly": ["1 Monat Trainingspläne, Workouts, Ernährungstracking und Körperscans · monatlich abgerechnet", "1 mois de programmes d’entraînement, séances, suivi nutritionnel et scans corporels · facturé mensuellement", "1 månad med träningsprogram, pass, kostspårning och kroppsskanningar · faktureras månadsvis", "1 måned med treningsplaner, økter, kostholdssporing og kroppsskanninger · faktureres månedlig", "1 måned med træningsplaner, træningspas, kostsporing og kropsscanninger · faktureres månedligt", "1 maand trainingsschema’s, workouts, voedingstracking en lichaamsscans · maandelijks gefactureerd", "1 mes de planes de entrenamiento, entrenamientos, seguimiento nutricional y escaneos corporales · facturado mensualmente", "1 mese di piani di allenamento, workout, monitoraggio alimentare e scansioni corporee · fatturato mensilmente"],
  "Setcraft yearly membership": ["Setcraft Jahresmitgliedschaft", "Abonnement annuel Setcraft", "Setcraft årsmedlemskap", "Setcraft årsmedlemskap", "Setcraft årsmedlemskab", "Setcraft jaarlidmaatschap", "Suscripción anual de Setcraft", "Abbonamento annuale Setcraft"],
  "Setcraft monthly membership": ["Setcraft Monatsmitgliedschaft", "Abonnement mensuel Setcraft", "Setcraft månadsmedlemskap", "Setcraft månedsmedlemskap", "Setcraft månedsmedlemskab", "Setcraft maandlidmaatschap", "Suscripción mensual de Setcraft", "Abbonamento mensile Setcraft"],
  "Yearly": ["Jährlich", "Annuel", "Årsvis", "Årlig", "Årligt", "Jaarlijks", "Anual", "Annuale"],
  "How your free trial works": ["So funktioniert deine kostenlose Testphase", "Comment fonctionne votre essai gratuit", "Så fungerar din gratis provperiod", "Slik fungerer den gratis prøveperioden din", "Sådan fungerer din gratis prøveperiode", "Zo werkt je gratis proefperiode", "Cómo funciona tu prueba gratuita", "Come funziona la tua prova gratuita"],
  "Subscription details": ["Abo-Details", "Détails de l’abonnement", "Prenumerationsinformation", "Abonnementsdetaljer", "Abonnementsoplysninger", "Abonnementsgegevens", "Detalles de la suscripción", "Dettagli dell’abbonamento"],
  "{name} is a 1-year subscription that renews automatically for {price}. It includes training plans, guided workouts, nutrition tracking and body scans for the whole year.": ["{name} ist ein 1-Jahres-Abo, das sich automatisch für {price} verlängert. Es umfasst Trainingspläne, geführte Workouts, Ernährungstracking und Körperscans für das ganze Jahr.", "{name} est un abonnement d’un an renouvelé automatiquement au prix de {price}. Il inclut les programmes d’entraînement, les séances guidées, le suivi nutritionnel et les scans corporels pendant toute l’année.", "{name} är en prenumeration på 1 år som förnyas automatiskt för {price}. Den omfattar träningsprogram, guidade pass, kostspårning och kroppsskanningar under hela året.", "{name} er et abonnement på 1 år som fornyes automatisk for {price}. Det inkluderer treningsplaner, guidede økter, kostholdssporing og kroppsskanninger hele året.", "{name} er et abonnement på 1 år, der automatisk fornyes for {price}. Det omfatter træningsplaner, guidede træningspas, kostsporing og kropsscanninger hele året.", "{name} is een abonnement van 1 jaar dat automatisch wordt verlengd voor {price}. Het omvat trainingsschema’s, begeleide workouts, voedingstracking en lichaamsscans voor het hele jaar.", "{name} es una suscripción de 1 año que se renueva automáticamente por {price}. Incluye planes de entrenamiento, entrenamientos guiados, seguimiento nutricional y escaneos corporales durante todo el año.", "{name} è un abbonamento di 1 anno che si rinnova automaticamente a {price}. Include piani di allenamento, workout guidati, monitoraggio alimentare e scansioni corporee per tutto l’anno."],
  "{name} is a 1-month subscription that renews automatically for {price}. It includes training plans, guided workouts, nutrition tracking and body scans for the whole month.": ["{name} ist ein 1-Monats-Abo, das sich automatisch für {price} verlängert. Es umfasst Trainingspläne, geführte Workouts, Ernährungstracking und Körperscans für den ganzen Monat.", "{name} est un abonnement d’un mois renouvelé automatiquement au prix de {price}. Il inclut les programmes d’entraînement, les séances guidées, le suivi nutritionnel et les scans corporels pendant tout le mois.", "{name} är en prenumeration på 1 månad som förnyas automatiskt för {price}. Den omfattar träningsprogram, guidade pass, kostspårning och kroppsskanningar under hela månaden.", "{name} er et abonnement på 1 måned som fornyes automatisk for {price}. Det inkluderer treningsplaner, guidede økter, kostholdssporing og kroppsskanninger hele måneden.", "{name} er et abonnement på 1 måned, der automatisk fornyes for {price}. Det omfatter træningsplaner, guidede træningspas, kostsporing og kropsscanninger hele måneden.", "{name} is een abonnement van 1 maand dat automatisch wordt verlengd voor {price}. Het omvat trainingsschema’s, begeleide workouts, voedingstracking en lichaamsscans voor de hele maand.", "{name} es una suscripción de 1 mes que se renueva automáticamente por {price}. Incluye planes de entrenamiento, entrenamientos guiados, seguimiento nutricional y escaneos corporales durante todo el mes.", "{name} è un abbonamento di 1 mese che si rinnova automaticamente a {price}. Include piani di allenamento, workout guidati, monitoraggio alimentare e scansioni corporee per tutto il mese."],
  "It starts with a 14-day free trial. Payment is charged to your {store} account when the trial ends.": ["Es beginnt mit einer 14-tägigen kostenlosen Testphase. Die Zahlung wird nach Ende der Testphase über dein {store}-Konto abgebucht.", "Il commence par un essai gratuit de 14 jours. Le paiement est débité de votre compte {store} à la fin de l’essai.", "Den börjar med en gratis provperiod på 14 dagar. Betalningen debiteras ditt {store}-konto när provperioden tar slut.", "Det starter med en gratis prøveperiode på 14 dager. Betalingen belastes {store}-kontoen din når prøveperioden er over.", "Det starter med en gratis prøveperiode på 14 dage. Betalingen trækkes på din {store}-konto, når prøveperioden slutter.", "Het begint met een gratis proefperiode van 14 dagen. De betaling wordt na afloop van de proefperiode via je {store}-account in rekening gebracht.", "Empieza con una prueba gratuita de 14 días. El pago se cargará a tu cuenta de {store} cuando termine la prueba.", "Inizia con una prova gratuita di 14 giorni. Il pagamento viene addebitato sul tuo account {store} al termine della prova."],
  "Payment is charged to your {store} account at confirmation of purchase.": ["Die Zahlung wird bei Bestätigung des Kaufs über dein {store}-Konto abgebucht.", "Le paiement est débité de votre compte {store} à la confirmation de l’achat.", "Betalningen debiteras ditt {store}-konto när köpet bekräftas.", "Betalingen belastes {store}-kontoen din når kjøpet bekreftes.", "Betalingen trækkes på din {store}-konto, når købet bekræftes.", "De betaling wordt bij bevestiging van de aankoop via je {store}-account in rekening gebracht.", "El pago se cargará a tu cuenta de {store} al confirmar la compra.", "Il pagamento viene addebitato sul tuo account {store} alla conferma dell’acquisto."],
  "The subscription renews at the same price unless it is canceled at least 24 hours before the end of the current period. Manage or cancel it anytime in your {store} account settings.": ["Das Abo verlängert sich zum gleichen Preis, sofern es nicht mindestens 24 Stunden vor Ende des aktuellen Zeitraums gekündigt wird. Du kannst es jederzeit in deinen {store}-Kontoeinstellungen verwalten oder kündigen.", "L’abonnement est renouvelé au même prix, sauf résiliation au moins 24 heures avant la fin de la période en cours. Vous pouvez le gérer ou le résilier à tout moment dans les réglages de votre compte {store}.", "Prenumerationen förnyas till samma pris om den inte sägs upp minst 24 timmar före slutet av den aktuella perioden. Hantera eller säg upp den när som helst i inställningarna för ditt {store}-konto.", "Abonnementet fornyes til samme pris med mindre det sies opp minst 24 timer før slutten av gjeldende periode. Administrer eller si opp når som helst i innstillingene for {store}-kontoen din.", "Abonnementet fornyes til samme pris, medmindre det opsiges mindst 24 timer før udgangen af den aktuelle periode. Administrer eller opsig det når som helst i indstillingerne for din {store}-konto.", "Het abonnement wordt tegen dezelfde prijs verlengd, tenzij je het ten minste 24 uur voor het einde van de huidige periode opzegt. Beheer of annuleer het op elk moment in je {store}-accountinstellingen.", "La suscripción se renueva al mismo precio salvo que se cancele al menos 24 horas antes del final del periodo actual. Puedes gestionarla o cancelarla en cualquier momento en los ajustes de tu cuenta de {store}.", "L’abbonamento si rinnova allo stesso prezzo, a meno che non venga annullato almeno 24 ore prima della fine del periodo in corso. Puoi gestirlo o annullarlo in qualsiasi momento nelle impostazioni del tuo account {store}."],
  "Terms of Use (EULA)": ["Nutzungsbedingungen (EULA)", "Conditions d’utilisation (EULA)", "Användarvillkor (EULA)", "Bruksvilkår (EULA)", "Brugsvilkår (EULA)", "Gebruiksvoorwaarden (EULA)", "Condiciones de uso (EULA)", "Termini d’uso (EULA)"],
  "Privacy Policy": ["Datenschutzerklärung", "Politique de confidentialité", "Integritetspolicy", "Personvernerklæring", "Privatlivspolitik", "Privacybeleid", "Política de privacidad", "Informativa sulla privacy"],
  "What's included": ["Das ist enthalten", "Ce qui est inclus", "Det här ingår", "Dette er inkludert", "Det er inkluderet", "Wat je krijgt", "Qué incluye", "Cosa include"],
  "Weekly training plans built for your goal": ["Wöchentliche Trainingspläne für dein Ziel", "Programmes d’entraînement hebdomadaires adaptés à votre objectif", "Veckovisa träningsprogram för ditt mål", "Ukentlige treningsplaner laget for målet ditt", "Ugentlige træningsplaner til dit mål", "Wekelijkse trainingsschema's voor jouw doel", "Planes de entrenamiento semanales para tu objetivo", "Piani di allenamento settimanali per il tuo obiettivo"],
  "Guided workouts with set, rep and weight logging": ["Geführte Workouts mit Protokoll für Sätze, Wiederholungen und Gewicht", "Séances guidées avec suivi des séries, répétitions et charges", "Guidade pass med logg för set, reps och vikt", "Veiledede økter med logging av sett, repetisjoner og vekt", "Guidede træninger med log af sæt, gentagelser og vægt", "Begeleide trainingen met logboek voor sets, herhalingen en gewicht", "Entrenamientos guiados con registro de series, repeticiones y peso", "Allenamenti guidati con registro di serie, ripetizioni e carichi"],
  "Nutrition, calorie and water tracking": ["Ernährungs-, Kalorien- und Wassertracking", "Suivi de la nutrition, des calories et de l’hydratation", "Spårning av kost, kalorier och vatten", "Sporing av kosthold, kalorier og vann", "Sporing af kost, kalorier og vand", "Voeding, calorieën en water bijhouden", "Seguimiento de nutrición, calorías y agua", "Monitoraggio di alimentazione, calorie e acqua"],
  "Body scans and progress charts": ["Körperscans und Fortschrittsdiagramme", "Scans corporels et graphiques de progression", "Kroppsskanningar och framstegsdiagram", "Kroppsskanninger og fremgangsgrafer", "Kropsscanninger og fremskridtsgrafer", "Lichaamsscans en voortgangsgrafieken", "Escaneos corporales y gráficos de progreso", "Scansioni corporee e grafici dei progressi"],
  "Every monthly or yearly period includes full access to all of the above.": ["Jeder Monats- oder Jahreszeitraum umfasst vollen Zugriff auf alle oben genannten Funktionen.", "Chaque période mensuelle ou annuelle inclut un accès complet à tout ce qui précède.", "Varje månads- eller årsperiod ger full tillgång till allt ovan.", "Hver måneds- eller årsperiode gir full tilgang til alt over.", "Hver måneds- eller årsperiode giver fuld adgang til alt ovenfor.", "Elke maand- of jaarperiode geeft volledige toegang tot alles hierboven.", "Cada periodo mensual o anual incluye acceso completo a todo lo anterior.", "Ogni periodo mensile o annuale include l’accesso completo a tutto quanto sopra."],
  "Full access for 12 months · {price}/month, billed yearly": ["Voller Zugriff für 12 Monate · {price}/Monat, jährlich abgerechnet", "Accès complet pendant 12 mois · {price}/mois, facturé annuellement", "Full tillgång i 12 månader · {price}/månad, faktureras årsvis", "Full tilgang i 12 måneder · {price}/måned, faktureres årlig", "Fuld adgang i 12 måneder · {price}/måned, faktureres årligt", "Volledige toegang voor 12 maanden · {price}/maand, jaarlijks gefactureerd", "Acceso completo durante 12 meses · {price}/mes, facturado anualmente", "Accesso completo per 12 mesi · {price}/mese, fatturato annualmente"],
  "Full access for 1 month · billed monthly": ["Voller Zugriff für 1 Monat · monatlich abgerechnet", "Accès complet pendant 1 mois · facturé mensuellement", "Full tillgång i 1 månad · faktureras månadsvis", "Full tilgang i 1 måned · faktureres månedlig", "Fuld adgang i 1 måned · faktureres månedligt", "Volledige toegang voor 1 maand · maandelijks gefactureerd", "Acceso completo durante 1 mes · facturado mensualmente", "Accesso completo per 1 mese · fatturato mensilmente"],
  "Unlock full plan": [
    "Vollständigen Plan freischalten",
    "Débloquer le programme complet",
    "Lås upp hela planen",
    "Lås opp hele planen",
    "Lås hele planen op",
    "Ontgrendel het volledige plan",
    "Desbloquear el plan completo",
    "Sblocca il piano completo"
  ],
  "Day 1": [
    "Tag 1",
    "Jour 1",
    "Dag 1",
    "Dag 1",
    "Dag 1",
    "Dag 1",
    "Día 1",
    "Giorno 1"
  ],
  "Day 12": [
    "Tag 12",
    "Jour 12",
    "Dag 12",
    "Dag 12",
    "Dag 12",
    "Dag 12",
    "Día 12",
    "Giorno 12"
  ],
  "Explore your full plan": [
    "Entdecke deinen vollständigen Plan",
    "Découvrez votre programme complet",
    "Utforska hela din plan",
    "Utforsk hele planen din",
    "Udforsk hele din plan",
    "Ontdek je volledige plan",
    "Explora tu plan completo",
    "Esplora il tuo piano completo"
  ],
  "Two days left in your trial": [
    "Noch zwei Tage kostenlos testen",
    "Encore deux jours d’essai",
    "Två dagar kvar av provperioden",
    "To dager igjen av prøveperioden",
    "To dage tilbage af prøveperioden",
    "Nog twee dagen proefperiode",
    "Quedan dos días de prueba",
    "Restano due giorni di prova"
  ],
  "Your membership begins": [
    "Deine Mitgliedschaft beginnt",
    "Votre abonnement commence",
    "Ditt medlemskap börjar",
    "Medlemskapet ditt begynner",
    "Dit medlemskab starter",
    "Je lidmaatschap begint",
    "Comienza tu suscripción",
    "Inizia il tuo abbonamento"
  ],
  "Your plan is ready": [
    "Dein Plan ist bereit",
    "Votre programme est prêt",
    "Din plan är klar",
    "Planen din er klar",
    "Din plan er klar",
    "Je plan is klaar",
    "Tu plan está listo",
    "Il tuo piano è pronto"
  ],
  "View full week": [
    "Ganze Woche ansehen",
    "Voir toute la semaine",
    "Visa hela veckan",
    "Se hele uken",
    "Se hele ugen",
    "Bekijk de hele week",
    "Ver toda la semana",
    "Vedi tutta la settimana"
  ],
  "Choose your membership": [
    "Wähle deine Mitgliedschaft",
    "Choisissez votre abonnement",
    "Välj ditt medlemskap",
    "Velg medlemskap",
    "Vælg dit medlemskab",
    "Kies je lidmaatschap",
    "Elige tu suscripción",
    "Scegli il tuo abbonamento"
  ],
  "Train with Setcraft": [
    "Trainiere mit Setcraft",
    "Entraînez-vous avec Setcraft",
    "Träna med Setcraft",
    "Tren med Setcraft",
    "Træn med Setcraft",
    "Train met Setcraft",
    "Entrena con Setcraft",
    "Allenati con Setcraft"
  ],
  "Personalized weekly plans": [
    "Persönliche Wochenpläne",
    "Programmes hebdomadaires personnalisés",
    "Personliga veckoplaner",
    "Personlige ukeplaner",
    "Personlige ugeplaner",
    "Persoonlijke weekplannen",
    "Planes semanales personalizados",
    "Piani settimanali personalizzati"
  ],
  "Exercise guidance and workout tracking": [
    "Übungsanleitungen und Trainingsprotokoll",
    "Conseils et suivi des entraînements",
    "Övningsguider och träningslogg",
    "Øvelsesveiledning og treningslogg",
    "Øvelsesvejledning og træningslog",
    "Oefeninstructies en trainingslogboek",
    "Guías de ejercicios y registro de entrenamientos",
    "Guide agli esercizi e registro allenamenti"
  ],
  "Open my plan": [
    "Meinen Plan öffnen",
    "Ouvrir mon programme",
    "Öppna min plan",
    "Åpne planen min",
    "Åbn min plan",
    "Open mijn plan",
    "Abrir mi plan",
    "Apri il mio piano"
  ],
  "Opening your plan": [
    "Dein Plan wird geöffnet",
    "Ouverture du programme",
    "Öppnar din plan",
    "Åpner planen din",
    "Åbner din plan",
    "Je plan openen",
    "Abriendo tu plan",
    "Apertura del piano"
  ],
  "Start my 14-day trial": [
    "14 Tage kostenlos starten",
    "Commencer mes 14 jours gratuits",
    "Starta mina 14 gratisdagar",
    "Start mine 14 gratisdager",
    "Start mine 14 gratisdage",
    "Start mijn 14 gratis dagen",
    "Empezar mis 14 días gratis",
    "Inizia i miei 14 giorni gratis"
  ],
  "Continue with yearly": [
    "Jährlich fortfahren",
    "Continuer avec l’offre annuelle",
    "Fortsätt med årsplan",
    "Fortsett med årsplan",
    "Fortsæt med årsplan",
    "Ga verder met jaarlijks",
    "Continuar con el plan anual",
    "Continua con il piano annuale"
  ],
  "Continue with monthly": [
    "Monatlich fortfahren",
    "Continuer avec l’offre mensuelle",
    "Fortsätt med månadsplan",
    "Fortsett med månedsplan",
    "Fortsæt med månedsplan",
    "Ga verder met maandelijks",
    "Continuar con el plan mensual",
    "Continua con il piano mensile"
  ],
  "Billed {price} · auto-renews": [
    "Abrechnung {price} · verlängert sich automatisch",
    "Facturé {price} · renouvellement automatique",
    "Debiteras {price} · förnyas automatiskt",
    "Belastes {price} · fornyes automatisk",
    "Faktureres {price} · fornyes automatisk",
    "Gefactureerd {price} · automatisch verlengd",
    "Se cobra {price} · renovación automática",
    "Addebito {price} · rinnovo automatico"
  ],
  "{price}/month, billed yearly": [
    "{price}/Monat, jährlich abgerechnet",
    "{price}/mois, facturé annuellement",
    "{price}/månad, debiteras årsvis",
    "{price}/måned, betales årlig",
    "{price}/måned, betales årligt",
    "{price}/maand, jaarlijks gefactureerd",
    "{price}/mes, facturado anualmente",
    "{price}/mese, addebito annuale"
  ],
  "/year": ["/Jahr", "/an", "/år", "/år", "/år", "/jaar", "/año", "/anno"],
  "/month": [
    "/Monat",
    "/mois",
    "/månad",
    "/måned",
    "/måned",
    "/maand",
    "/mes",
    "/mese"
  ],
  "Payment is unavailable right now": [
    "Zahlung ist gerade nicht verfügbar",
    "Le paiement est indisponible pour le moment",
    "Betalning är inte tillgänglig just nu",
    "Betaling er utilgjengelig akkurat nå",
    "Betaling er ikke tilgængelig lige nu",
    "Betalen is momenteel niet beschikbaar",
    "El pago no está disponible ahora",
    "Il pagamento non è disponibile al momento"
  ],
  "Your plan is saved. Please try again later.": [
    "Dein Plan ist gespeichert. Versuche es später erneut.",
    "Votre programme est enregistré. Réessayez plus tard.",
    "Din plan är sparad. Försök igen senare.",
    "Planen din er lagret. Prøv igjen senere.",
    "Din plan er gemt. Prøv igen senere.",
    "Je plan is opgeslagen. Probeer het later opnieuw.",
    "Tu plan está guardado. Inténtalo más tarde.",
    "Il tuo piano è salvato. Riprova più tardi."
  ],
  "How old are you?": [
    "Wie alt bist du?",
    "Quel âge avez-vous ?",
    "Hur gammal är du?",
    "Hvor gammel er du?",
    "Hvor gammel er du?",
    "Hoe oud ben je?",
    "¿Cuántos años tienes?",
    "Quanti anni hai?"
  ],
  "Enter an age from 13 to 100": [
    "Gib ein Alter von 13 bis 100 ein",
    "Saisissez un âge entre 13 et 100 ans",
    "Ange en ålder mellan 13 och 100",
    "Angi en alder fra 13 til 100",
    "Angiv en alder fra 13 til 100",
    "Voer een leeftijd van 13 tot 100 in",
    "Introduce una edad entre 13 y 100",
    "Inserisci un’età tra 13 e 100"
  ]
};
String? planCheckoutTranslation(String language, String text) {
  final index = _locales.indexOf(language);
  return index < 0 ? null : _copy[text]?[index];
}

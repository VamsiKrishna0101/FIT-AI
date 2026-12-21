// Mochi's in-app lines share the app's eight non-English language families.
const _locales = ['de', 'fr', 'sv', 'no', 'da', 'nl', 'es', 'it'];
const _copy = <String, List<String>>{
  "+{amount} kg more than last time. You're getting stronger": [
    "+{amount} kg mehr als letztes Mal. Du wirst stärker",
    "+{amount} kg de plus que la dernière fois. Tu deviens plus fort",
    "+{amount} kg mer än förra gången. Du blir starkare",
    "+{amount} kg mer enn sist. Du blir sterkere",
    "+{amount} kg mere end sidst. Du bliver stærkere",
    "+{amount} kg meer dan vorige keer. Je wordt sterker",
    "+{amount} kg más que la última vez. Te estás haciendo más fuerte",
    "+{amount} kg in più dell’ultima volta. Stai diventando più forte"
  ],
  "{count} more reps than last time. Keep climbing": [
    "{count} Wiederholungen mehr als letztes Mal. Weiter so",
    "{count} répétitions de plus que la dernière fois. Continue",
    "{count} fler reps än förra gången. Fortsätt klättra",
    "{count} flere reps enn sist. Fortsett oppover",
    "{count} flere gentagelser end sidst. Bliv ved",
    "{count} herhalingen meer dan vorige keer. Blijf klimmen",
    "{count} repeticiones más que la última vez. Sigue subiendo",
    "{count} ripetizioni in più dell’ultima volta. Continua a salire"
  ],
  "New baseline set. Next time, we beat it": [
    "Neue Bestmarke gesetzt. Nächstes Mal schlagen wir sie",
    "Nouvelle référence posée. La prochaine fois, on la bat",
    "Ny baslinje satt. Nästa gång slår vi den",
    "Ny basis satt. Neste gang slår vi den",
    "Ny basis sat. Næste gang slår vi den",
    "Nieuwe basis gezet. Volgende keer verslaan we hem",
    "Nueva base marcada. La próxima vez la superamos",
    "Nuovo punto di partenza. La prossima volta lo battiamo"
  ],
  "{sets} sets in the bag. This is where it starts": [
    "{sets} Sätze geschafft. Hier fängt es an",
    "{sets} séries dans la poche. Tout commence ici",
    "{sets} set klara. Det är här det börjar",
    "{sets} sett i boks. Det er her det starter",
    "{sets} sæt i hus. Det er her, det starter",
    "{sets} sets binnen. Hier begint het",
    "{sets} series hechas. Aquí empieza todo",
    "{sets} serie fatte. È qui che inizia"
  ],
  "Day one of the glow up. I saw every rep": [
    "Tag eins deines Glow-ups. Ich habe jede Wiederholung gesehen",
    "Jour un de ta transformation. J’ai vu chaque répétition",
    "Dag ett av din glow up. Jag såg varje rep",
    "Dag én av glow-upen. Jeg så hver rep",
    "Dag ét af din glow up. Jeg så hver gentagelse",
    "Dag één van je glow-up. Ik zag elke herhaling",
    "Día uno de tu glow up. Vi cada repetición",
    "Giorno uno del tuo glow up. Ho visto ogni ripetizione"
  ],
  "{sets} sets, {reps} reps. You showed up and it shows": [
    "{sets} Sätze, {reps} Wiederholungen. Du warst da, und man sieht es",
    "{sets} séries, {reps} répétitions. Tu étais là et ça se voit",
    "{sets} set, {reps} reps. Du dök upp och det syns",
    "{sets} sett, {reps} reps. Du møtte opp, og det synes",
    "{sets} sæt, {reps} gentagelser. Du mødte op, og det kan ses",
    "{sets} sets, {reps} herhalingen. Je kwam opdagen en dat zie je",
    "{sets} series, {reps} repeticiones. Apareciste y se nota",
    "{sets} serie, {reps} ripetizioni. Ti sei presentato e si vede"
  ],
  "Another one done. Stronger than yesterday": [
    "Wieder eins geschafft. Stärker als gestern",
    "Encore une de faite. Plus fort qu’hier",
    "Ett till klart. Starkare än igår",
    "Enda en ferdig. Sterkere enn i går",
    "Endnu en klaret. Stærkere end i går",
    "Weer eentje klaar. Sterker dan gisteren",
    "Otro más hecho. Más fuerte que ayer",
    "Un altro fatto. Più forte di ieri"
  ],
  "Workout locked in. I'm so proud of you": [
    "Training im Kasten. Ich bin so stolz auf dich",
    "Séance validée. Je suis tellement fier de toi",
    "Passet är klart. Jag är så stolt över dig",
    "Økta er i boks. Jeg er så stolt av deg",
    "Træningen er i hus. Jeg er så stolt af dig",
    "Training binnen. Ik ben zo trots op je",
    "Entreno completado. Estoy muy orgulloso de ti",
    "Allenamento chiuso. Sono così fiero di te"
  ],
  "{min} minutes of pure work. Main character energy": [
    "{min} Minuten pure Arbeit. Hauptfigur-Energie",
    "{min} minutes de pur effort. Énergie de personnage principal",
    "{min} minuter rent jobb. Huvudperson-energi",
    "{min} minutter rent arbeid. Hovedperson-energi",
    "{min} minutters rent arbejde. Hovedperson-energi",
    "{min} minuten puur werk. Hoofdpersonage-energie",
    "{min} minutos de puro trabajo. Energía de protagonista",
    "{min} minuti di puro lavoro. Energia da protagonista"
  ],
  "Best set": [
    "Bester Satz",
    "Meilleure série",
    "Bästa set",
    "Beste sett",
    "Bedste sæt",
    "Beste set",
    "Mejor serie",
    "Serie migliore"
  ],
  "{xp} XP to level {level}": [
    "{xp} XP bis Level {level}",
    "{xp} XP avant le niveau {level}",
    "{xp} XP till nivå {level}",
    "{xp} XP til nivå {level}",
    "{xp} XP til niveau {level}",
    "{xp} XP tot level {level}",
    "{xp} XP para el nivel {level}",
    "{xp} XP al livello {level}"
  ],
  "Workout done! That's how progress is made": [
    "Training geschafft! So entsteht Fortschritt",
    "Séance terminée ! C’est comme ça qu’on progresse",
    "Passet klart! Det är så framsteg skapas",
    "Økta er ferdig! Det er sånn fremgang skapes",
    "Træningen er klaret! Sådan skabes fremskridt",
    "Training klaar! Zo boek je vooruitgang",
    "¡Entreno hecho! Así se progresa",
    "Allenamento fatto! È così che si progredisce"
  ],
  "Rest day. Recovery builds muscle too": [
    "Ruhetag. Auch Erholung baut Muskeln auf",
    "Jour de repos. La récupération construit aussi le muscle",
    "Vilodag. Återhämtning bygger också muskler",
    "Hviledag. Restitusjon bygger også muskler",
    "Hviledag. Restitution bygger også muskler",
    "Rustdag. Herstel bouwt ook spieren op",
    "Día de descanso. Recuperarse también construye músculo",
    "Giorno di riposo. Anche il recupero costruisce muscoli"
  ],
  "Workout done today. Proud of you!": [
    "Heute trainiert. Ich bin stolz auf dich!",
    "Séance faite aujourd’hui. Bravo à vous !",
    "Dagens pass är klart. Jag är stolt över dig!",
    "Dagens økt er gjort. Jeg er stolt av deg!",
    "Dagens træning er klaret. Jeg er stolt af dig!",
    "Training van vandaag gedaan. Ik ben trots op je!",
    "Entreno de hoy hecho. ¡Qué orgullo!",
    "Allenamento di oggi fatto. Che orgoglio!"
  ],
  "Let's build your plan for this week": [
    "Lass uns deinen Plan für diese Woche erstellen",
    "Créons votre plan pour cette semaine",
    "Nu bygger vi din plan för veckan",
    "La oss lage planen din for denne uken",
    "Lad os lave din plan for denne uge",
    "Laten we je plan voor deze week maken",
    "Vamos a crear tu plan para esta semana",
    "Creiamo il tuo piano per questa settimana"
  ],
  "I'm building your week right now": [
    "Ich erstelle gerade deine Woche",
    "Je prépare votre semaine en ce moment",
    "Jag bygger din vecka just nu",
    "Jeg lager uken din akkurat nå",
    "Jeg bygger din uge lige nu",
    "Ik maak je week nu klaar",
    "Estoy preparando tu semana ahora mismo",
    "Sto preparando la tua settimana proprio ora"
  ],
  "Got it ✓": [
    "Verstanden ✓",
    "C’est noté ✓",
    "Uppfattat ✓",
    "Skjønner ✓",
    "Forstået ✓",
    "Begrepen ✓",
    "Entendido ✓",
    "Capito ✓"
  ],
  "Nice pick 👌": [
    "Gute Wahl 👌",
    "Bon choix 👌",
    "Bra val 👌",
    "Godt valg 👌",
    "Godt valg 👌",
    "Goede keuze 👌",
    "Buena elección 👌",
    "Ottima scelta 👌"
  ],
  "Love that 💪": [
    "Stark 💪",
    "J’adore 💪",
    "Gillar det 💪",
    "Elsker det 💪",
    "Elsker det 💪",
    "Top 💪",
    "Me encanta 💪",
    "Mi piace 💪"
  ],
  "Noted ✨": [
    "Notiert ✨",
    "Noté ✨",
    "Noterat ✨",
    "Notert ✨",
    "Noteret ✨",
    "Genoteerd ✨",
    "Anotado ✨",
    "Annotato ✨"
  ],
  "Nice to meet you, {name}! 👋": [
    "Schön, dich kennenzulernen, {name}! 👋",
    "Ravi de vous rencontrer, {name} ! 👋",
    "Kul att träffas, {name}! 👋",
    "Hyggelig å møte deg, {name}! 👋",
    "Dejligt at møde dig, {name}! 👋",
    "Leuk je te ontmoeten, {name}! 👋",
    "¡Encantado de conocerte, {name}! 👋",
    "Piacere di conoscerti, {name}! 👋"
  ],
  "{count} days in a row. Who even are you 🔥": [
    "{count} Tage am Stück. Wer bist du bitte? 🔥",
    "{count} jours d’affilée. Mais qui êtes-vous ? 🔥",
    "{count} dagar i rad. Vem är du ens? 🔥",
    "{count} dager på rad. Hvem er du egentlig? 🔥",
    "{count} dage i træk. Hvem er du lige? 🔥",
    "{count} dagen op rij. Wie ben jij eigenlijk? 🔥",
    "{count} días seguidos. ¿Quién eres? 🔥",
    "{count} giorni di fila. Ma chi sei? 🔥"
  ],
  "+{amount} kg more than last time 💪": [
    "+{amount} kg mehr als letztes Mal 💪",
    "+{amount} kg de plus que la dernière fois 💪",
    "+{amount} kg mer än förra gången 💪",
    "+{amount} kg mer enn sist 💪",
    "+{amount} kg mere end sidst 💪",
    "+{amount} kg meer dan vorige keer 💪",
    "+{amount} kg más que la última vez 💪",
    "+{amount} kg in più dell’ultima volta 💪"
  ],
  "{count} more reps than last time 💪": [
    "{count} Wiederholungen mehr als letztes Mal 💪",
    "{count} répétitions de plus que la dernière fois 💪",
    "{count} fler reps än förra gången 💪",
    "{count} flere reps enn sist 💪",
    "{count} flere gentagelser end sidst 💪",
    "{count} herhalingen meer dan vorige keer 💪",
    "{count} repeticiones más que la última vez 💪",
    "{count} ripetizioni in più dell’ultima volta 💪"
  ],
  "First one logged. Great start ✅": [
    "Das erste ist geschafft. Starker Anfang ✅",
    "Première séance enregistrée. Excellent début ✅",
    "Första passet loggat. Bra start ✅",
    "Første økt logget. God start ✅",
    "Første træning logget. God start ✅",
    "Eerste training gelogd. Goed begin ✅",
    "Primer entreno registrado. Gran comienzo ✅",
    "Primo allenamento registrato. Ottimo inizio ✅"
  ],
  // Mochi's first-visit tour (features/tour).
  "Hi, I'm Mochi, your coach. Let me show you around": [
    "Hi, ich bin Mochi, dein Coach. Ich zeig dir alles",
    "Salut, je suis Mochi, votre coach. Je vous fais visiter",
    "Hej, jag är Mochi, din coach. Jag visar dig runt",
    "Hei, jeg er Mochi, treneren din. Jeg viser deg rundt",
    "Hej, jeg er Mochi, din coach. Jeg viser dig rundt",
    "Hoi, ik ben Mochi, je coach. Ik laat je alles zien",
    "¡Hola! Soy Mochi, tu coach. Te enseño todo",
    "Ciao, sono Mochi, il tuo coach. Ti faccio fare un giro"
  ],
  "This is your week. Every day you train fills in here": [
    "Das ist deine Woche. Jeder Trainingstag füllt sich hier",
    "Voici votre semaine. Chaque jour d’entraînement se remplit ici",
    "Det här är din vecka. Varje dag du tränar fylls i här",
    "Dette er uken din. Hver dag du trener fylles inn her",
    "Det her er din uge. Hver dag du træner udfyldes her",
    "Dit is je week. Elke dag dat je traint vult zich hier",
    "Esta es tu semana. Cada día que entrenas se marca aquí",
    "Questa è la tua settimana. Ogni giorno di allenamento si riempie qui"
  ],
  "This is how ready your body is today. High means push hard, low means take it easy":
      [
    "So bereit ist dein Körper heute. Hoch heißt Vollgas, niedrig heißt locker bleiben",
    "Voici à quel point votre corps est prêt aujourd’hui. Haut : à fond, bas : on y va doucement",
    "Så redo är din kropp i dag. Högt betyder kör hårt, lågt betyder ta det lugnt",
    "Så klar er kroppen din i dag. Høyt betyr gi jernet, lavt betyr ta det rolig",
    "Så klar er din krop i dag. Højt betyder giv den gas, lavt betyder tag den med ro",
    "Zo klaar is je lichaam vandaag. Hoog betekent vol gas, laag betekent rustig aan",
    "Así de listo está tu cuerpo hoy. Alto: a tope. Bajo: con calma",
    "Ecco quanto è pronto il tuo corpo oggi. Alto: spingi forte. Basso: vai piano"
  ],
  "This is today's workout. Tap it when you're ready to lift": [
    "Das ist dein Training für heute. Tipp drauf, wenn du loslegen willst",
    "Voici la séance du jour. Touchez-la quand vous êtes prêt à soulever",
    "Det här är dagens pass. Tryck när du är redo att lyfta",
    "Dette er dagens økt. Trykk når du er klar til å løfte",
    "Det her er dagens træning. Tryk når du er klar til at løfte",
    "Dit is de training van vandaag. Tik erop als je klaar bent om te tillen",
    "Este es tu entreno de hoy. Tócalo cuando estés listo para levantar",
    "Questo è l’allenamento di oggi. Toccalo quando sei pronto a sollevare"
  ],
  "Your food for today. Hit your protein and I'm happy": [
    "Dein Essen für heute. Schaff dein Protein und ich bin glücklich",
    "Votre alimentation du jour. Atteignez vos protéines et je suis content",
    "Din mat för i dag. Nå ditt protein så är jag glad",
    "Maten din for i dag. Nå proteinmålet ditt, så er jeg glad",
    "Din mad i dag. Ram dit protein, så er jeg glad",
    "Je eten voor vandaag. Haal je eiwitten en ik ben blij",
    "Tu comida de hoy. Llega a tu proteína y seré feliz",
    "Il tuo cibo di oggi. Raggiungi le proteine e sono felice"
  ],
  "Tap here every time you drink a glass of water": [
    "Tipp hier jedes Mal, wenn du ein Glas Wasser trinkst",
    "Touchez ici chaque fois que vous buvez un verre d’eau",
    "Tryck här varje gång du dricker ett glas vatten",
    "Trykk her hver gang du drikker et glass vann",
    "Tryk her hver gang du drikker et glas vand",
    "Tik hier telkens als je een glas water drinkt",
    "Toca aquí cada vez que bebas un vaso de agua",
    "Tocca qui ogni volta che bevi un bicchiere d’acqua"
  ],
  "Update your weight and body info here so your plan keeps fitting you": [
    "Aktualisiere hier Gewicht und Körperdaten, damit dein Plan zu dir passt",
    "Mettez à jour votre poids et vos mesures ici pour que votre plan vous corresponde",
    "Uppdatera vikt och kroppsinfo här så att planen fortsätter passa dig",
    "Oppdater vekt og kroppsinfo her så planen fortsatt passer deg",
    "Opdater vægt og kropsinfo her, så din plan bliver ved med at passe dig",
    "Werk hier je gewicht en lichaamsgegevens bij zodat je plan blijft passen",
    "Actualiza aquí tu peso y tus datos para que tu plan siga encajando contigo",
    "Aggiorna qui peso e dati del corpo così il piano resta su misura per te"
  ],
  "That's your day! Let's get to work": [
    "Das ist dein Tag! Ran an die Arbeit",
    "Voilà votre journée ! Au travail",
    "Det var din dag! Nu kör vi",
    "Det var dagen din! Nå setter vi i gang",
    "Det var din dag! Lad os gå i gang",
    "Dat is je dag! Aan de slag",
    "¡Ese es tu día! A trabajar",
    "Questa è la tua giornata! Al lavoro"
  ],
  "This is where you train. Quick tour!": [
    "Hier trainierst du. Kurze Tour!",
    "C’est ici que vous vous entraînez. Petite visite !",
    "Här tränar du. Snabb rundtur!",
    "Her trener du. Kjapp omvisning!",
    "Her træner du. Hurtig rundvisning!",
    "Hier train je. Snelle rondleiding!",
    "Aquí es donde entrenas. ¡Tour rápido!",
    "Qui ti alleni. Giro veloce!"
  ],
  "Every exercise lives here, with how-to guides. Look up any move": [
    "Hier sind alle Übungen mit Anleitungen. Schau dir jede Bewegung an",
    "Tous les exercices sont ici, avec des guides. Cherchez n’importe quel mouvement",
    "Alla övningar finns här, med guider. Slå upp vilken rörelse som helst",
    "Alle øvelser finnes her, med veiledning. Slå opp hvilken som helst bevegelse",
    "Alle øvelser bor her, med guides. Slå enhver bevægelse op",
    "Alle oefeningen staan hier, met uitleg. Zoek elke beweging op",
    "Aquí están todos los ejercicios, con guías. Busca cualquier movimiento",
    "Qui trovi tutti gli esercizi, con le guide. Cerca qualsiasi movimento"
  ],
  "Tap a day to see or plan that day's workout": [
    "Tipp auf einen Tag, um sein Training zu sehen oder zu planen",
    "Touchez un jour pour voir ou planifier sa séance",
    "Tryck på en dag för att se eller planera dagens pass",
    "Trykk på en dag for å se eller planlegge økten",
    "Tryk på en dag for at se eller planlægge dagens træning",
    "Tik op een dag om de training te zien of te plannen",
    "Toca un día para ver o planear su entreno",
    "Tocca un giorno per vedere o pianificare il suo allenamento"
  ],
  "Today's workout. Hit start and I'll track every set with you": [
    "Dein Training für heute. Tipp auf Start und ich zähle jeden Satz mit",
    "La séance du jour. Lancez-la et je suis chaque série avec vous",
    "Dagens pass. Tryck på start så följer jag varje set med dig",
    "Dagens økt. Trykk start, så følger jeg hvert sett med deg",
    "Dagens træning. Tryk start, så følger jeg hvert sæt med dig",
    "De training van vandaag. Druk op start en ik volg elke set met je",
    "El entreno de hoy. Dale a empezar y registro cada serie contigo",
    "L’allenamento di oggi. Premi inizia e seguo ogni serie con te"
  ],
  "These are today's moves. Tap Edit to swap or add exercises": [
    "Das sind die Übungen für heute. Tipp auf Bearbeiten zum Tauschen oder Hinzufügen",
    "Voici les exercices du jour. Touchez Modifier pour en changer ou en ajouter",
    "Det här är dagens övningar. Tryck på Redigera för att byta eller lägga till",
    "Dette er dagens øvelser. Trykk Rediger for å bytte eller legge til",
    "Det her er dagens øvelser. Tryk Rediger for at bytte eller tilføje",
    "Dit zijn de oefeningen van vandaag. Tik op Bewerken om te wisselen of toe te voegen",
    "Estos son los ejercicios de hoy. Toca Editar para cambiar o añadir",
    "Questi sono gli esercizi di oggi. Tocca Modifica per cambiarli o aggiungerne"
  ],
  "Your full week's plan. I built it from your goals": [
    "Dein Plan für die ganze Woche. Ich hab ihn aus deinen Zielen gebaut",
    "Le plan de toute votre semaine. Je l’ai créé à partir de vos objectifs",
    "Hela veckans plan. Jag byggde den utifrån dina mål",
    "Planen for hele uken. Jeg laget den ut fra målene dine",
    "Hele ugens plan. Jeg byggede den ud fra dine mål",
    "Je plan voor de hele week. Ik heb hem gemaakt op basis van je doelen",
    "El plan de toda tu semana. Lo hice a partir de tus objetivos",
    "Il piano di tutta la settimana. L’ho creato dai tuoi obiettivi"
  ],
  "Save your own workouts here and reuse them anytime": [
    "Speichere hier eigene Trainings und nutze sie jederzeit wieder",
    "Enregistrez vos propres séances ici et réutilisez-les quand vous voulez",
    "Spara dina egna pass här och använd dem när du vill",
    "Lagre dine egne økter her og bruk dem igjen når som helst",
    "Gem dine egne træninger her og brug dem igen når som helst",
    "Bewaar hier je eigen trainingen en gebruik ze wanneer je wilt",
    "Guarda aquí tus propios entrenos y reúsalos cuando quieras",
    "Salva qui i tuoi allenamenti e riusali quando vuoi"
  ],
  "Now you know Train. Let's lift!": [
    "Jetzt kennst du Training. Los geht’s!",
    "Vous connaissez l’entraînement. On soulève !",
    "Nu kan du Träning. Dags att lyfta!",
    "Nå kan du Trening. La oss løfte!",
    "Nu kender du Træning. Lad os løfte!",
    "Nu ken je Trainen. Aan de gewichten!",
    "Ya conoces Entrenar. ¡A levantar!",
    "Ora conosci Allenamento. Si solleva!"
  ],
  "This is your body page. Let me explain": [
    "Das ist deine Körperseite. Ich erklär’s dir",
    "Voici la page de votre corps. Je vous explique",
    "Det här är din kroppssida. Jag förklarar",
    "Dette er kroppssiden din. Jeg forklarer",
    "Det her er din kropsside. Jeg forklarer",
    "Dit is je lichaamspagina. Ik leg het uit",
    "Esta es la página de tu cuerpo. Te explico",
    "Questa è la pagina del tuo corpo. Ti spiego"
  ],
  "Switch here: Planned shows what's coming, Trained shows what you've done": [
    "Wechsle hier: Geplant zeigt, was kommt, Trainiert zeigt, was du geschafft hast",
    "Basculez ici : Prévu montre ce qui arrive, Entraîné montre ce que vous avez fait",
    "Växla här: Planerat visar vad som kommer, Tränat visar vad du har gjort",
    "Bytt her: Planlagt viser hva som kommer, Trent viser hva du har gjort",
    "Skift her: Planlagt viser, hvad der kommer, Trænet viser, hvad du har gjort",
    "Wissel hier: Gepland toont wat komt, Getraind toont wat je gedaan hebt",
    "Cambia aquí: Planificado muestra lo que viene, Entrenado lo que ya hiciste",
    "Cambia qui: Pianificato mostra cosa arriva, Allenato cosa hai già fatto"
  ],
  "Tap here to look back at past weeks": [
    "Tipp hier, um vergangene Wochen anzusehen",
    "Touchez ici pour revoir les semaines passées",
    "Tryck här för att se tidigare veckor",
    "Trykk her for å se tidligere uker",
    "Tryk her for at se tidligere uger",
    "Tik hier om eerdere weken terug te zien",
    "Toca aquí para ver semanas anteriores",
    "Tocca qui per rivedere le settimane passate"
  ],
  "This map shows your muscles. Tap any muscle to see its exercises": [
    "Diese Karte zeigt deine Muskeln. Tipp auf einen Muskel für seine Übungen",
    "Cette carte montre vos muscles. Touchez un muscle pour voir ses exercices",
    "Kartan visar dina muskler. Tryck på en muskel för att se dess övningar",
    "Kartet viser musklene dine. Trykk på en muskel for å se øvelsene",
    "Kortet viser dine muskler. Tryk på en muskel for at se dens øvelser",
    "Deze kaart toont je spieren. Tik op een spier om de oefeningen te zien",
    "Este mapa muestra tus músculos. Toca uno para ver sus ejercicios",
    "Questa mappa mostra i tuoi muscoli. Tocca un muscolo per vedere i suoi esercizi"
  ],
  "Flip between your front and back": [
    "Wechsle zwischen Vorder- und Rückseite",
    "Passez de l’avant à l’arrière",
    "Växla mellan fram- och baksida",
    "Bytt mellom forside og bakside",
    "Skift mellem for- og bagside",
    "Wissel tussen voor- en achterkant",
    "Cambia entre frente y espalda",
    "Passa dal davanti al dietro"
  ],
  "Your weight and body measurements live here. Update them every week or two to see real change":
      [
    "Hier sind dein Gewicht und deine Maße. Aktualisiere sie alle ein, zwei Wochen, um echte Veränderung zu sehen",
    "Votre poids et vos mensurations sont ici. Mettez-les à jour toutes les une ou deux semaines pour voir le vrai changement",
    "Här finns din vikt och dina mått. Uppdatera dem varje eller varannan vecka för att se verklig förändring",
    "Her ligger vekten og målene dine. Oppdater dem hver eller annenhver uke for å se ekte endring",
    "Her bor din vægt og dine mål. Opdater dem hver eller hver anden uge for at se ægte forandring",
    "Hier staan je gewicht en maten. Werk ze elke week of twee bij om echte verandering te zien",
    "Aquí están tu peso y tus medidas. Actualízalos cada una o dos semanas para ver el cambio real",
    "Qui ci sono peso e misure. Aggiornali ogni una o due settimane per vedere il vero cambiamento"
  ],
  "Your body, all in one place": [
    "Dein Körper, alles an einem Ort",
    "Votre corps, tout au même endroit",
    "Din kropp, allt på ett ställe",
    "Kroppen din, alt på ett sted",
    "Din krop, alt samlet ét sted",
    "Je lichaam, alles op één plek",
    "Tu cuerpo, todo en un solo lugar",
    "Il tuo corpo, tutto in un posto"
  ],
  "This is where you see how far you've come!": [
    "Hier siehst du, wie weit du gekommen bist!",
    "C’est ici que vous voyez tout le chemin parcouru !",
    "Här ser du hur långt du har kommit!",
    "Her ser du hvor langt du har kommet!",
    "Her ser du, hvor langt du er nået!",
    "Hier zie je hoe ver je gekomen bent!",
    "¡Aquí ves todo lo que has avanzado!",
    "Qui vedi quanta strada hai fatto!"
  ],
  "Pick a time range: this week, this month or longer": [
    "Wähle einen Zeitraum: diese Woche, diesen Monat oder länger",
    "Choisissez une période : cette semaine, ce mois-ci ou plus",
    "Välj en period: den här veckan, den här månaden eller längre",
    "Velg en periode: denne uken, denne måneden eller lenger",
    "Vælg en periode: denne uge, denne måned eller længere",
    "Kies een periode: deze week, deze maand of langer",
    "Elige un periodo: esta semana, este mes o más",
    "Scegli un periodo: questa settimana, questo mese o di più"
  ],
  "Add photos here. Later you'll compare them and see the change": [
    "Füge hier Fotos hinzu. Später vergleichst du sie und siehst die Veränderung",
    "Ajoutez des photos ici. Plus tard, vous les comparerez pour voir le changement",
    "Lägg till foton här. Senare jämför du dem och ser förändringen",
    "Legg til bilder her. Senere sammenligner du dem og ser endringen",
    "Tilføj billeder her. Senere sammenligner du dem og ser forandringen",
    "Voeg hier foto’s toe. Later vergelijk je ze en zie je de verandering",
    "Añade fotos aquí. Luego las compararás y verás el cambio",
    "Aggiungi foto qui. Più avanti le confronterai e vedrai il cambiamento"
  ],
  "Every day you showed up. Keep it going!": [
    "Jeder Tag, an dem du da warst. Bleib dran!",
    "Chaque jour où vous étiez là. Continuez !",
    "Varje dag du dök upp. Fortsätt så!",
    "Hver dag du møtte opp. Fortsett sånn!",
    "Hver dag du mødte op. Bliv ved!",
    "Elke dag dat je er was. Ga zo door!",
    "Cada día que apareciste. ¡Sigue así!",
    "Ogni giorno in cui ci sei stato. Continua così!"
  ],
  "Which muscles you trained most, and which need more love": [
    "Welche Muskeln du am meisten trainiert hast und welche mehr Liebe brauchen",
    "Les muscles que vous travaillez le plus, et ceux qui ont besoin de plus d’attention",
    "Vilka muskler du tränat mest, och vilka som behöver mer kärlek",
    "Hvilke muskler du har trent mest, og hvilke som trenger mer kjærlighet",
    "Hvilke muskler du har trænet mest, og hvilke der trænger til mere kærlighed",
    "Welke spieren je het meest trainde, en welke meer liefde nodig hebben",
    "Qué músculos entrenaste más y cuáles necesitan más cariño",
    "Quali muscoli hai allenato di più e quali hanno bisogno di più amore"
  ],
  "Your lifts over time. Watch the numbers go up": [
    "Deine Gewichte im Verlauf. Sieh zu, wie die Zahlen steigen",
    "Vos charges au fil du temps. Regardez les chiffres grimper",
    "Dina lyft över tid. Se siffrorna gå upp",
    "Løftene dine over tid. Se tallene gå opp",
    "Dine løft over tid. Se tallene stige",
    "Je lifts door de tijd. Zie de cijfers stijgen",
    "Tus levantamientos con el tiempo. Mira cómo suben los números",
    "I tuoi carichi nel tempo. Guarda i numeri salire"
  ],
  "Down here: your body changes, your food and your daily trends": [
    "Hier unten: deine Körperveränderungen, dein Essen und deine täglichen Trends",
    "Ici en bas : l’évolution de votre corps, votre alimentation et vos tendances du jour",
    "Här nere: dina kroppsförändringar, din mat och dina dagliga trender",
    "Her nede: kroppsendringene dine, maten din og de daglige trendene",
    "Hernede: dine kropsforandringer, din mad og dine daglige tendenser",
    "Hier beneden: je lichaamsveranderingen, je eten en je dagelijkse trends",
    "Aquí abajo: los cambios de tu cuerpo, tu comida y tus tendencias diarias",
    "Qui sotto: i cambiamenti del corpo, il cibo e le tendenze giornaliere"
  ],
  "Keep training and these charts will grow with you": [
    "Trainier weiter und diese Diagramme wachsen mit dir",
    "Continuez à vous entraîner et ces graphiques grandiront avec vous",
    "Fortsätt träna så växer de här diagrammen med dig",
    "Fortsett å trene, så vokser disse diagrammene med deg",
    "Bliv ved med at træne, så vokser disse grafer med dig",
    "Blijf trainen en deze grafieken groeien met je mee",
    "Sigue entrenando y estas gráficas crecerán contigo",
    "Continua ad allenarti e questi grafici cresceranno con te"
  ],
  "Skip tour": [
    "Tour überspringen",
    "Passer la visite",
    "Hoppa över rundturen",
    "Hopp over omvisningen",
    "Spring rundvisningen over",
    "Rondleiding overslaan",
    "Saltar el tour",
    "Salta il tour"
  ],
  "Tap anywhere to continue": [
    "Tippe irgendwo, um weiterzumachen",
    "Touchez n’importe où pour continuer",
    "Tryck var som helst för att fortsätta",
    "Trykk hvor som helst for å fortsette",
    "Tryk hvor som helst for at fortsætte",
    "Tik ergens om verder te gaan",
    "Toca en cualquier lugar para continuar",
    "Tocca ovunque per continuare"
  ],
  "Tap to finish": [
    "Tippe zum Beenden",
    "Touchez pour terminer",
    "Tryck för att avsluta",
    "Trykk for å fullføre",
    "Tryk for at afslutte",
    "Tik om af te ronden",
    "Toca para terminar",
    "Tocca per finire"
  ],
  "{current} of {total}": [
    "{current} von {total}",
    "{current} sur {total}",
    "{current} av {total}",
    "{current} av {total}",
    "{current} af {total}",
    "{current} van {total}",
    "{current} de {total}",
    "{current} di {total}"
  ],
  "Replay Mochi's tour": [
    "Mochis Tour wiederholen",
    "Revoir la visite de Mochi",
    "Visa Mochis rundtur igen",
    "Se Mochis omvisning igjen",
    "Se Mochis rundvisning igen",
    "Mochi’s rondleiding opnieuw",
    "Repetir el tour de Mochi",
    "Rivedi il tour di Mochi"
  ],
  "Mochi will show you around each tab again": [
    "Mochi zeigt dir jeden Tab noch einmal",
    "Mochi vous refera visiter chaque onglet",
    "Mochi visar dig runt i varje flik igen",
    "Mochi viser deg rundt i hver fane igjen",
    "Mochi viser dig rundt i hver fane igen",
    "Mochi laat je elk tabblad opnieuw zien",
    "Mochi te volverá a enseñar cada pestaña",
    "Mochi ti mostrerà di nuovo ogni scheda"
  ],
  "Now let's look at Train. I'll take you there": [
    "Jetzt schauen wir uns Training an. Ich bring dich hin",
    "Passons à Entraînement. Je vous y emmène",
    "Nu tittar vi på Träning. Jag tar dig dit",
    "Nå ser vi på Trening. Jeg tar deg dit",
    "Nu kigger vi på Træning. Jeg tager dig med",
    "Nu kijken we naar Trainen. Ik breng je erheen",
    "Ahora veamos Entrenar. Te llevo",
    "Ora diamo un’occhiata ad Allenati. Ti ci porto io"
  ],
  "Next up: Body. Come with me": [
    "Als Nächstes: Körper. Komm mit",
    "Ensuite : Corps. Suivez-moi",
    "Nästa: Kropp. Följ med mig",
    "Neste: Kropp. Bli med meg",
    "Næste: Krop. Kom med mig",
    "Volgende: Lichaam. Kom mee",
    "Lo siguiente: Cuerpo. Ven conmigo",
    "Prossimo: Corpo. Vieni con me"
  ],
  "Last one: Progress. Let's go": [
    "Zum Schluss: Fortschritt. Los geht’s",
    "Dernier arrêt : Progrès. C’est parti",
    "Sista: Framsteg. Nu kör vi",
    "Den siste: Fremgang. Kom igjen",
    "Den sidste: Fremskridt. Lad os gå",
    "De laatste: Voortgang. Daar gaan we",
    "El último: Progreso. Vamos",
    "L’ultima: Progressi. Andiamo"
  ],
  "That's the whole tour! Let's get to work": [
    "Das war die ganze Tour! Ran an die Arbeit",
    "Voilà toute la visite ! Au travail",
    "Det var hela rundturen! Nu sätter vi igång",
    "Det var hele omvisningen! Nå setter vi i gang",
    "Det var hele rundvisningen! Lad os gå i gang",
    "Dat was de hele rondleiding! Aan de slag",
    "¡Ese fue todo el tour! A trabajar",
    "Ecco tutto il tour! Al lavoro"
  ],
};

String? coachTranslation(String locale, String text) {
  final index = _locales.indexOf(locale);
  return index < 0 ? null : _copy[text]?[index];
}

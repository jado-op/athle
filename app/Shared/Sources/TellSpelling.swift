import Foundation

/// Tell ATHLE reads what athletes really type (owner, 2026-12-08: "it should be able to detect everything with
/// misspelling"): typos ("tomorow", "sholder", "torunament"), chat spelling ("tmrw", "prac", "cant"), German
/// typed without umlauts ("muede", "pruefung"), stretched words ("soooo tired") and number words ("two days").
/// Runs before `TellParser` reads a sentence, on the phone, Foundation only (the harness tests it).
///
/// It only ever corrects towards a word the parser knows, never a word that is already a real word it keeps a
/// list of (so "tried" never becomes "tired", "gave" never "game"), and leaves names after "vs" alone.
public enum TellSpelling {
    /// The whole correction: aliases, umlauts, stretched letters, typos, then number words.
    public static func correct(_ text: String) -> String {
        let fixed = fixWords(translate(text))
        return numberWords(fixed)
    }

    // MARK: Words

    /// Every word the parser's lists use, split from their phrases, plus the server's words (`TellLexicon`).
    /// Rebuilt once when the downloaded lexicon changes.
    static var vocabulary: Set<String> {
        let (lexicon, generation) = TellLexiconStore.shared.state
        cacheLock.lock(); defer { cacheLock.unlock() }
        if let cached = cache, cached.generation == generation { return cached.words }
        var all: [String] = TellParser.vocabularySources.flatMap { $0 }
        all += TellParser.weekdays.flatMap(\.names) + TellParser.months.flatMap(\.names)
        all += TellParser.regionWords.flatMap(\.0) + TellParser.areaWords.flatMap(\.0) + TellParser.goalWords.flatMap(\.0)
        all += (extra + " " + parserWords).split(whereSeparator: { $0 == " " || $0 == "\n" }).map(String.init)
        all += lexicon.allWords
        var words = Set<String>()
        for phrase in all {
            for word in TellParser.tokens(phrase.lowercased()) where word.count >= 3 && !word.contains(where: \.isNumber) { words.insert(word) }
        }
        cache = (generation, words)
        return words
    }
    nonisolated(unsafe) private static var cache: (generation: Int, words: Set<String>)?
    private static let cacheLock = NSLock()

    /// Real words never corrected: the built-in list plus the server's `keep`.
    static func isCommon(_ word: String) -> Bool {
        common.contains(word) || TellLexiconStore.shared.lexicon.keep.contains(word)
    }

    /// Words used inside the parser's functions rather than its lists.
    static let extra = """
    practice practices training trainings session workout workouts game games match matches tournament tournaments meet meets race races \
    tomorrow today tonight yesterday morning afternoon evening weekend week weeks month next last this until till through \
    cancelled canceled cancel postponed moved rescheduled called extra double scrimmage scrimmages coach team teammates \
    sick ill travel travelling traveling holiday holidays vacation exams exam school study studying finals midterms quiz test tests \
    season preseason offseason dryland start starts begins ends over \
    faint fainted fainting collapsed unconscious breathe breathing breath dizzy seizure headache headaches concussion teamtraining mannschaftstraining \
    hurts hurt hurting pain painful injured injury sprained twisted pulled strained sore tired \
    want wanna goal goals improve better become faster stronger \
    minutes minute hours hour only just have time plenty \
    won lost draw tied beat scored played final finals placed came finished \
    gym weights lifted lifting legs leg upper lower body chest back shoulders arms core abs \
    push pull ups pushups situps squats deadlifts bench rows curls lunges planks \
    against versus heute morgen gestern übermorgen vorgestern training spiel turnier wettkampf krank reise urlaub ferien \
    prüfung prüfungen klausur klausuren schule müde kaputt platt schmerzen verletzt knie schulter rücken hüfte \
    einheit woche wochenende nächste nächsten abgesagt fällt verschoben gewonnen verloren unentschieden \
    one two three four five six seven eight nine ten eleven twelve fifteen twenty thirty forty fifty sixty hundred \
    eins zwei drei vier fünf sechs sieben acht neun zehn zwanzig dreißig hundert
    """


    /// Every word in TellParser.swift's own text (its inline lists), so the edit distance never "corrects" a word the parser
    /// reads. Regenerate when the parser gains words: python3 tools/tell-words.py (prints this list).
    static let parserWords = """
    abbekommen abend abends aber abgesagt abi abiprüfung abitur able about abs absolutely accelerate acceleration \
    accelerations access ache aches achilles achillessehne aching acht achy acl act actually add adductor adductors \
    adduktoren aerobicfitness afraid after afternoon again against agile agility ahnung airdyne alive all alla alle \
    allenamento alles almost alright also always amazing amiga amigo and anderthalb anfang angehauen angeschlagen \
    angestoßen angst ankle ankles annual another anpfiff anstatt anstoß anstrengend antritt antun anxiety anxious any \
    anymore aplazado apr april arch are aren arm arme arms arnold arrive arsch asking assault assist assists asthma \
    asthmaanfall atemnot athletiktraining atmen attack attacks attend auf aufgeregt aufgeschlagen aufregung auftreten aug \
    augen august aus ausdauer ausfallschritte ausflug ausgefallen ausgelaugt auswärts auswärtsspiel award away awful back \
    bad badly ball band bands bandscheibe banged bank bankdrücken bar barbell barbells barely baseball baseline basketball \
    battery bauch bauchübungen beat beaten because become bed bedeutet been beenden beep beerdigung before begin beginning \
    beginnt begins behind bei beim bein beinahe beinarbeit beinbeuger beine beinpresse beintraining bekam bekomm bekommen \
    belly bench benched bend beschleunigung beschäftigt besser best bet better beugen bewegen beweglich beweglichkeit \
    bewusstlos bicep biceps big bike biked bin bio biology bis bisschen bit bitte bizeps black blacked blackout blood blow \
    blurry body bodyweight booty born bounced bout bouts box boyfriend bracket brale break breath breathe breathing brennt \
    bringe broke broken bronchitis brother brought bruder bruise bruised brust brustbein brustenge brustkorb brustschmerz \
    brutal bug bugs bulgarian bulgarians bumped bunch burn burned burning burns burnt busy but bye bänder bänderriss cabe \
    cabeza cable cables calf called calves cambiado came camp can cancel cancelad cancelado canceled cancell cancelled \
    cannot cant car cardio cards career carrera carries carry catch caught cerebrale challenge championship championships \
    chances change changed cheftrainer chem chemistry chest chill chills chin chinups choke christmas ciao class classes \
    cleans clear cleared clearing clicking climber clock clocked closed clue coach cold collapsed collarbone collided \
    collision colpo com combine come coming commotion commozione compet compete competing competition completely \
    concentrate concentration concuss concussed concussion concussions conditioning conference confidence confident \
    confused conmoci consciousness consigo contest convulsion cooked cool cooper copenhagen core corona couch coughing \
    could couldn coup course court cousin covid cracked cramp cramping cramps crash crashed crazy crunches crushed cuff cup \
    curl curls cut cuts cutting cycled cycling dabei dad dafür daily danach danke dann darf darm das daumen day days dbs \
    dead deadlift deadlifts deal dec december decent defeated dehnen del deliberately delts dem den denn depressed \
    depressiv der derby des desmaiei desmay desmayo destroyed dez dezember did didn didnt die dienstag dienstags diese \
    diesen dieses difficulty dije dio dips direction dislocated districts dizziness dizzy doch does doesn doesnt dog doing \
    dolor dolore doms don done donnerstag donnerstags dont door doppeleinheit dor double doubleheader douleur down dragging \
    drained draw drawn dreht drei dribbling drills dritte dritten dritter druck drug dry dryland drückt dual duals due \
    duele dull dumbbell dumbbells dumbell dumbells dunk durch during each earlier early easy eat eigengewicht eight ein \
    eine eineinhalb einen einer einheit einheiten eins einschließlich either elbow elbowed elbows eleven elf ellbogen \
    ellenbogen elliptical end ende endet endgeschwindigkeit ending endless ends endurance energie energy enferma enfermo \
    eng enge english entra entrenamiento entspannt entweder entzündet entzündung envie equipment erg ergo ergometer \
    erholung erkältet erkältung erlaubnis erledigt erneut erschöpft erste ersten erster erstes essay etwas eve even evening \
    event eventuell every everything exam examen exams excited exercised exhausted exist explosiv explosive extensions \
    extra extrem extremely eye face fahre fahren fahrrad failed faint fainted fainting faire fall familienfeier family \
    farmer farmi faschingsferien fast faster father fatigue fatigued feb februar february feel feeling feelings feels feet \
    fell felt ferien ferse fersen fertig fever fieber field film final finale finals finden findet fine finger fingers \
    finished finishes first fit fitness fitnessband fitnessstudio fitter five flat flexibility flexible flexor flexors \
    fliege fliegen flight flu flug flutter fly flying flys focus focused foggy fokus food foot football footwork for \
    forearm forearms forget form fortnite forty forward four fourth fracture fractured free frei freien freigegeben freitag \
    freitags french fresh freund freundin freundschaftsspiel fri friday fridays fried friend friendly friends frisch from \
    front früh full fun funeral funny fuß fußsohle fällt fühl fühle fühlt fünf für füße gains game games ganz ganze ganzer \
    gas gassed gave gebrochen gefallen gefragt gefühle gegen gehabt gehauen gehirnerschütterung geht gehts geknallt gekotzt \
    gekriegt gelandet gelaufen gelenkig gemacht genug geprellt geradelt geräte gesagt geschafft geschlagen geschossen \
    geschrieben geschwollen geschwommen gesicht gespielt gesprintet gestern gestoßen gestürzt gesund gesäß get getroffen \
    getting gewicht gewinnen gewonnen gezerrt gibt gimnasio girlfriend gives giving glaube glute glutes goal goals goblet \
    going golf golpe gone gonna good got grade grandma grandpa great grippaler grippe groggy groin gut guten gym hab habe \
    haben hacerme had haha hahaha halb halbe halbfinale half hallo hals halsschmerzen halsweh halswirbel hammies hamstring \
    hamstrings hand handball handgelenk hands hang hanging hantel hantelbank hanteln happen happening hard hardly harm \
    harming hart has hasn hasse hat hate hatte hatten hattrick hauptsächlich hausaufgaben have haven having hay head \
    headache headaches headed header heading heads health healthy heart heats heavy heben heel heels heftig heimspiel \
    heimtraining heißt hell hello her herbstferien here hermana hermano herself herz herzen heute hex hey high higher hiit \
    hill himself hinge hinter hip hips his history hit hits hiya hoch hochzeit hockey hoffnungslos hold holiday holidays \
    hollow home homework hope hopeless horrible horse hotel hour hours house how hrs humple hurt hurting hurts hände hätte \
    hätten hättest höchstgeschwindigkeit höher höllisch hüft hüftbeuger hüfte hüften ice ich idea ill immer improve incline \
    including infection infekt ing injured injury inning ins insane instabil instead intense intervals into inverted \
    invitational irregular isn isnt ist its jahre jamboree jammed jan januar january jaw jede jeden jello jelly jetzt jog \
    joggen jogging jul juli july jump jumping jumps jun june juni just jänner kabelzug kann kannst kaputt karten kaum keep \
    keeps kein keine keinen kept kettlebell kettlebells keys kick kicked kickoff kill killed killer killin killing kills \
    kilos kind kinda kinn klaren klassenarbeit klassenarbeiten klassenfahrt klausur klausuren klausurenphase klimmzugstange \
    klimmzüge kms knackered knackt knee kneecap kneed knees knie kniebeuge kniebeugen kniescheibe knock knocked know \
    knöchel komisch komme kommende kommenden kommendes komplett kondition konnte konzentration konzentrieren kopf kopfball \
    kopfschmerzen kopfstoß kopfverletzung kopfweh kraft krafteinheit kraftraum krafttraining krampf krampfanfall krank \
    kreuz kreuzband kreuzheben kribbelt krieg kräftiger krämpfe kränklich kurz kurzhantel kurzhanteln können könnte \
    könntest körper labrum lacrosse lahm land landed landmine langhantel laps last lat late later lats latzug lauf laufband \
    laufen lbs league leaving leben leg legs leicht leichte leider leiste leisten lendenwirbel lernen lernphase less lesson \
    let letzte letzten letzter lieber liegestütze life lift lifted lifting ligaspiel light lightheaded like limping little \
    live living loads locked locker lol long longer loop los lose losgeht losing loss lost lot lots lottery lower \
    lowerstrength lowrunning luft luftnot lumbar lunge lunges lying länger läufe läuft machen machine machines machucar \
    madre magen mai mais make mal male mama man mannschaft mannschaftstraining many mar marathon march mareada mareado \
    matar match matches math matt matter max maxed maximum maxspeed may maybe mcl mean meaning med medicine medizinball \
    meet meets mehr mein meine meinem meinen meiner meint meisterschaft meisterschaften meniscus meniskus mental mentally \
    meters mich mid middle midterm midterms mies might migraine migräne mild mile miles military min mindset minecraft ming \
    mini minor mins minute minuten minutes minutos mir miss missed missing mit mitmachen mitspieler mitspielerin mitte \
    mittwoch mittwochs mobility moderate moin mom mon monate monday mondays mono montag montags more morgen morgens morir \
    morire morning mornings morrer mostly mother mourir move moved moves movido mrs much mum muskelfaserriss muskelkater \
    muss mutter mvp myself mär märz möchte müde nach nachmittag nachmittags nacken nao nase nationals nauseous nearly neck \
    need nehmen nein nement nerves nervous nervös neujahr neun never new next nice nicht nie niederlage niemals niente \
    night nine ning noch nochmal nogym non nonstop noodles noon nope nordic nordics normal normally nose not nov november \
    now nuestra nuestro numb numbness nunca nur nächste nächsten nächster nächstes oberarm oberkörper oberschenkel oblique \
    obliques oct october oder off offseason ohne ohnmacht ohnmächtig ohp okay okt oktober oma one only opa opener opening \
    ordentlich ordnung osterferien other our out over overhead own padre pain painful pains pallof pancada panic \
    panikattacken papa para partido pas pass passed passen passing past patella patellar pause pausentag pec pecho pecs \
    peito peloton performance perhaps period pero petto peux pfingstferien phone physics pitch place placed plan plank \
    planks plantar plate plates platt platz play played playing playoff playoffs plays please plenty plus plyo plyometrics \
    plyos point points poisoning poitrine pokal pokalspiel poorly pop popped possibly postponed pounding pounds power \
    powerful prac practice practiceoff practiceon pre prellung preseason presentation press pressure pride prize probably \
    probetraining problem progress project prop proper protocol prüfung prüfungen prüfungsphase prüfungswoche puck puedo \
    puked puking pull pulldown pulldowns pulled pulls pullup pullups pump punch punched punktspiel purpose push pushed \
    pushups put quad quads qualifier qualifiers quarter quarterfinal quarterfinals quarters que quero quicker quiero \
    quitarme quiz quizzes rac race races racing rack radfahren raffle rained raise raises ran rast rather rdl rdls ready \
    real really reason recital recover recovered recovery regatta regeneration regionals reise reisen relaxed remind remis \
    rennen rennrad repeat reps reschedule rescheduled resistance respirar respirare respirer rest resting rib ribs richtig \
    richtiges riesco right ring rippe rippen ritz ritze ritzen road rode rolled romanian room roommate rope rotator rough \
    round row rowed rower rowing rows rubbery rudergerät rudern rugby ruhetag rumpf run running runny russian rücken sagt \
    sagte said saison saisonbeginn saisonende saisonstart saisonvorbereitung samstag samstags sat saturday saturdays save \
    say says scared schienbein schlafen schlapp schlecht schlimm schläfe schlüsselbein schmerz schmerzen schmerzfrei \
    schmerzhaft schmerzt schneetraining schneller schnellkraft schon school schools schreibt schularbeit schularbeiten \
    schule schullandheim schulter schulterdrücken schultern schuss schwarz schwer schwester schwimmen schwindel schwindelig \
    schwindlig schwänzen schädel science score scored screening scrimmage scrimmaging season seated sec sechs second \
    seconds sectionals sehr seilspringen sein seit seizure selbst selbstbewusst selbstmord selbstmordgedanken \
    selbstvertrauen self seltsam sem semifinal semifinals semis sep sept september servus session set sets setzt seven \
    shall shape sharp shattered she shifted shin shins shoes shoot shooting short shot should shoulder shoulders show \
    showcase shuttles sich sicher sick side sieben siegten significa silvester sin since sind sinn sister sit sito sitting \
    situps six skierg skill skills skip skipped skipping skull slammed sled sleep slight slightly sluggish smacked \
    smalltalk smashed smith smoked snow snowed soccer sofa softball solid sollte sollten some something sommerferien \
    sonnabend sonntag sonntags sore soreness sorge spanish speed spent spiel spiele spielen spielt spieltag spielte spine \
    spinning splints split sportskill sprain sprained spring springen sprint sprinted sprinten sprinting sprints spritzig \
    spritzigkeit sprunggelenk sprungkraft sprungtraining sprünge squat squats stabbing stair stairmaster stamina \
    standardized stark starke start started starten startet starting starts state states statt stattdessen stechen stechend \
    steht steif steißbein step sterben sternum sticht stick stiff still stinging stolpert stomach stop stopped straight \
    straighten strain strained strange strecken strength strep stressed stressige strong stronger struck struggl struggled \
    stubbed studio study studying stunde stunden sturz stärker suic suicidal suicidarme suicidarmi suicide suicider \
    suicides suicidio suizid suizidgedanken summer sun sunday sundays sup super sure suspended svenut swam swelling swim \
    swimming swings swollen sätze tackle tackled tactics tag tage tagen tailbone take taking taktik tank taub team teammate \
    teammates teams teamtraining tear technik technique temple tempo ten tendinitis tendonitis tengo tenho tennis ter \
    terrible test testa tests testspiel texted than thank thanks thanksgiving that the them themselves then theraband there \
    they thigh think thinking third this though thoughts three threw throat throbbing through throwing thru thrust thrusts \
    thu thumb thur thurs thursday thursdays thx tie tied tiene tight tightness til till time tingling tiny tip tired \
    tiredness toast today toe toes told tomorrow ton tonight tons too took top tor tore torn torneo tot total totally touch \
    tough tournament tourney town track train trained trainer trainiere trainieren trainiert training trainingsfrei \
    trainingslager trap traps travel traveling travell travelling treadmill treino trial triathlon tricep triceps trick \
    trip trizeps trockentraining trotzdem trouble tryout tryouts tschüss tue tuer tues tuesday tuesdays tun turn turnier \
    tut tweak tweaked twelve twice twisted twists two uccidermi uhr uhrzeit umbringen umgekippt umgeknickt unable \
    unbearable unconscious und under unentschieden uns unser unsere unstable unterarm unterarme unterricht unterwegs until \
    upcoming upper upperbody upperstrength ups urge urlaub use used usually vacation vanoui vater verbessern verdreht \
    vereinstraining vergangenen vergessen vergiss verlegt verletze verletzen verletzt verletzung verlieren verloren \
    verpasse verpassen verreisen verreist verschoben verstaucht versus vertical verticaljump verwirrt very veux viaje vida \
    video viel viele vielleicht vier viertelfinale visiting viver vivere vivir vivre voglio volleyball vom vomit vomited \
    vomiting von vor vorbei vorbereitung vorbereitungsphase vorgestern vormittags vorverlegt wade waden wadenkrampf wait \
    wake walk walkthrough wall wann wanna want wants war waren warum was wasn water weather wed wedding wednesday \
    wednesdays week weekend weeks weg wegen wegfahren weh weight weightroom weights weihnachten weihnachtsferien weil weird \
    weiss weiß welche welcher welches well wellagain wen wendig wendigkeit wenig weniger wenn went wer werde werden were \
    wertlos weshalb weswegen wettbewerb wettkampf whacked what whats when where whereas whether which while who whole \
    wholebody why widerstandsband widerstandsbänder wie wieder wieso will win winter winterferien wir wirbelsäule wirklich \
    wish wissen with without woche wochen wochenende wollen wollte won wont woozy work worked workout world worn worried \
    worries worst worthless would wouldn wrecked wrist wrists wrong wrote wurde wurden während wäre würde yard yeah year \
    yearly yep yes yesterday yet you your zeh zehen zehn zeit zerrung ziel ziele zone zonked zuhause zum zur zurück \
    zusammengebrochen zusammengestoßen zusammenstoß zusatztraining zwei zweite zweiten zweiter zwickt zwölf zäöü zäöüäöü \
    äöüß übel übelkeit über übermorgen übers
    """

    /// Real words that look like a typo of a known one ("tried" ~ "tired", "heat" ~ "head", "gave" ~ "game"):
    /// never corrected. Common English and German words; the parser's own words are safe anyway.
    static let common: Set<String> = Set("""
    spain france italy germany austria swiss brazil japan paris london berlin rome madrid pasta dying lonely worthless hopeless depressed panic anxiety attack asthma \
    lose loses losing geworden beim zum vom couldn wouldn shouldn didn doesn isn wasn weren hasn haven hadn don won aren ain mustn needn \
    nearly almost really early year yearly wait waiting trainers clear cleared pushed myself yourself kill die died \
    the a an and or but if then than that this these those there their they them we us our you your yours he she him her his \
    it its i me my mine was were is are am be been being have has had having do does did doing done will would shall should can \
    could may might must not no yes yeah yep nope ok okay so too very really just only also still even ever never always often \
    about above after again against all almost alone along already although among another any anyone anything anyway around as \
    at away because before behind below beside best better between both by came come comes coming could day days each early \
    else enough every everyone everything few find fine first for from full gave get gets getting give given gives go goes going \
    gone good got great half hand hard here high how however into just keep kept kind knew know known last late later least left \
    less let lets life like line little long look looked looking lot lots made make makes making many maybe mean means meant \
    more most much name near need needs new next nice now off old once one open other others out over own part past people \
    place plan put quite rather read ready right said same saw say says see seem seen set several show side since some something \
    sometimes soon sort still such sure take taken takes taking tell than thank thanks that the then there these thing things \
    think though thought through time times to told took toward tried tries try trying turn turned under up upon use used using \
    very want wanted wants way well went what when where which while who whole why will with within without word words work \
    worked works world would write wrote year years yet young \
    heat hear heal heard heart deal dear dead bead lead read real seal meal meat melt feet feel feels felt fell face pace rate \
    rice nice mice race lace care more code cure bore wore wire hire fire tire tires tires tried trie tries cried dried fried \
    black lack pack sack track crack snack stack hack jack back bank band hand land sand stand brand \
    life lift left list gift loft soft sift \
    lets less logs legs lags leg log lag \
    gate gave game came same name tame lame fame dame \
    tips lips hits hips ships chips dips trips \
    sock silk suck stick slick \
    rest test best west nest vest pest \
    form farm firm from \
    week weak wake woke \
    meet meat mate \
    hole whole hold holds told sold cold bold fold gold \
    near neat knee kneel \
    play plays played player players playing \
    class classes homework teacher teachers friends friend family mom dad parents brother sister home house car bus \
    phone text email message music movie game party birthday dinner lunch breakfast food water sleep slept bed \
    happy sad angry mad nervous excited bored stressed calm fun funny cool hot warm cold \
    morning noon night evening week month year \
    der die das und oder aber wenn dann als dass ist sind war waren bin bist hat habe haben hatte hatten wird werden \
    ich du er sie es wir ihr mein meine dein deine sein seine unser euer ein eine einen einem einer kein keine nicht \
    auch noch schon nur sehr mehr viel wenig ganz gut schlecht neu alt groß klein lang kurz hier dort jetzt immer nie \
    mit ohne für gegen über unter vor nach bei von zu aus auf in an um bis durch seit \
    machen mache macht gemacht gehen gehe geht gegangen kommen komme kommt gekommen sagen sage sagt gesagt \
    wollen will wollte können kann konnte müssen muss musste sollen soll sollte dürfen darf mögen mag möchte \
    tag tage woche monat jahr heute morgen abend nacht mittag zeit mal \
    schule lehrer freunde freund familie mama papa eltern bruder schwester haus auto essen wasser schlafen geschlafen bett
    """.split(whereSeparator: { $0 == " " || $0 == "\n" }).map(String.init))

    /// Chat spelling and common misspellings too far from the word for the edit distance.
    static let aliases: [String: String] = [
        // Days and times
        "tmrw": "tomorrow", "tmr": "tomorrow", "tmrow": "tomorrow", "tmmrw": "tomorrow", "tmorrow": "tomorrow", "2moro": "tomorrow",
        "2morrow": "tomorrow", "2mrw": "tomorrow", "tomoz": "tomorrow", "tomo": "tomorrow", "tdy": "today", "2day": "today",
        "tday": "today", "yday": "yesterday", "ytd": "yesterday", "yest": "yesterday", "ystrdy": "yesterday", "yesterdy": "yesterday",
        "tn": "tonight", "tonite": "tonight", "2nite": "tonight", "2night": "tonight", "wk": "week", "wks": "weeks", "wknd": "weekend",
        "wkend": "weekend", "weeknd": "weekend", "mins": "minutes", "hrs": "hours", "hr": "hour",
        "weds": "wednesday", "wednes": "wednesday", "wensday": "wednesday", "wendsday": "wednesday", "wednsday": "wednesday",
        "thur": "thursday", "thrus": "thursday", "thurday": "thursday", "thrusday": "thursday", "frday": "friday", "firday": "friday",
        "saterday": "saturday", "satuday": "saturday", "satday": "saturday", "sunady": "sunday", "tues": "tuesday", "tuseday": "tuesday",
        "teusday": "tuesday", "monady": "monday",
        // Training words
        "prac": "practice", "practise": "practice", "practises": "practices", "pracc": "practice", "pratice": "practice",
        "pactice": "practice", "prctice": "practice", "trainin": "training", "trainig": "training", "traning": "training",
        "workin": "working", "wrkout": "workout", "wrkt": "workout", "excercise": "exercise", "excersize": "exercise",
        "exersise": "exercise", "excercises": "exercises", "tourney": "tournament", "tourny": "tournament", "turney": "tournament",
        "scrim": "scrimmage", "scrimm": "scrimmage", "scrimage": "scrimmage", "comp": "competition",
        "pushup": "push-up", "pushups": "push-ups", "pressups": "push-ups", "situp": "sit-up", "situps": "sit-ups", "pullup": "pull-up",
        "pullups": "pull-ups", "chinups": "chin-ups", "chinup": "chin-up", "sqauts": "squats", "sqats": "squats", "deadlfit": "deadlift",
        // Body and how it feels
        "soar": "sore", "sorre": "sore", "hammy": "hamstring", "hammys": "hamstrings", "hammies": "hamstrings", "quadz": "quads",
        "calfs": "calves", "kneee": "knee", "ancle": "ankle", "ankel": "ankle", "shoudler": "shoulder",
        "sholder": "shoulder", "sholders": "shoulders", "shouder": "shoulder", "hurst": "hurts", "hrts": "hurts", "hurtin": "hurting",
        "tierd": "tired", "tird": "tired", "tiered": "tired", "exausted": "exhausted", "exhuasted": "exhausted", "sik": "sick",
        "canceld": "cancelled", "cancled": "cancelled", "cancelld": "cancelled", "canclled": "cancelled",
        "faintd": "fainted", "feinted": "fainted", "unconcious": "unconscious", "unconsious": "unconscious", "colapsed": "collapsed", "collapst": "collapsed", "breth": "breath", "breathin": "breathing",
        "conccussion": "concussion", "concusion": "concussion", "concusssion": "concussion",
        // Chat words
        "cant": "can't", "dont": "don't", "didnt": "didn't", "doesnt": "doesn't", "isnt": "isn't", "wasnt": "wasn't",
        "arent": "aren't", "werent": "weren't", "wont": "won't", "havent": "haven't", "hasnt": "hasn't", "couldnt": "couldn't",
        "shouldnt": "shouldn't", "wouldnt": "wouldn't", "im": "i'm", "ive": "i've", "id": "i'd", "theres": "there's",
        "thats": "that's", "whats": "what's", "u": "you", "ur": "your", "r": "are", "pls": "please", "plz": "please", "bc": "because",
        "cuz": "because", "cos": "because", "w": "with", "wit": "with", "w/o": "without", "rn": "right now", "abt": "about",
        "gotta": "got to", "sorta": "sort of", "alot": "a lot", "lotta": "lot of", 
        "realy": "really", "rly": "really", "rlly": "really", "vry": "very", "abit": "a bit", "lil": "little", 
        // German chat and missing umlauts the edit distance can't reach
        "heut": "heute", "morgn": "morgen", "gestan": "gestern", "trainng": "training", "nich": "nicht",
        "hab": "habe", "grad": "gerade", "bissl": "bisschen", "bisl": "bisschen", "bissel": "bisschen", "nen": "einen", 
        "fussball": "fußball", "fuss": "fuß", "fuesse": "füße", "gross": "groß", "muskelkatter": "muskelkater",
    ]

    // MARK: Other languages

    /// Server languages (`TellLexicon.languages`): their words and phrases become the English the parser reads,
    /// longest phrase first ("me duele la rodilla" → "hurts knee"). English and German need none of this.
    static func translate(_ text: String) -> String {
        let text = translateUnspaced(text)
        let (table, longest) = translations
        guard !table.isEmpty, let regex = try? NSRegularExpression(pattern: #"[\p{L}\p{M}][\p{L}\p{M}'’-]*"#) else { return text }
        let ns = text as NSString
        let matches = regex.matches(in: text, range: NSRange(location: 0, length: ns.length))
        let words = matches.map { ns.substring(with: $0.range) }
        var out = ""
        var cursor = 0
        var index = 0
        while index < matches.count {
            var found: (length: Int, to: String)?
            if let candidates = table[words[index]] {
                for length in stride(from: min(longest, matches.count - index), through: 1, by: -1) {
                    // Only words with nothing but spaces between them make a phrase.
                    let joined = (index..<(index + length)).allSatisfy { k in
                        k == index || ns.substring(with: NSRange(location: matches[k - 1].range.upperBound,
                                                                 length: matches[k].range.location - matches[k - 1].range.upperBound))
                            .allSatisfy(\.isWhitespace)
                    }
                    guard joined else { continue }
                    let key = words[index..<(index + length)].joined(separator: " ")
                    if let to = candidates[key] { found = (length, to); break }
                }
            }
            if let found {
                let start = matches[index].range.location
                let end = matches[index + found.length - 1].range.upperBound
                out += ns.substring(with: NSRange(location: cursor, length: start - cursor)) + found.to
                cursor = end
                index += found.length
            } else {
                index += 1
            }
        }
        return out + ns.substring(from: cursor)
    }

    /// First word → (whole phrase → English), and the longest phrase in words. Rebuilt when the lexicon changes.
    static var translations: ([String: [String: String]], Int) {
        let (lexicon, generation) = TellLexiconStore.shared.state
        cacheLock.lock(); defer { cacheLock.unlock() }
        if let cached = translationCache, cached.generation == generation { return (cached.table, cached.longest) }
        var table: [String: [String: String]] = [:]
        var longest = 1
        for code in lexicon.languages.keys.sorted() {
            for (from, to) in lexicon.languages[code]?.phrases ?? [:] {
                let parts = from.split(separator: " ").map(String.init)
                guard let first = parts.first else { continue }
                table[first, default: [:]][parts.joined(separator: " ")] = to
                longest = max(longest, parts.count)
            }
        }
        translationCache = (generation, table, min(longest, 8))
        return (table, min(longest, 8))
    }
    nonisolated(unsafe) private static var translationCache: (generation: Int, table: [String: [String: String]], longest: Int)?

    /// Japanese (and any script written without spaces): a phrase is found inside the text, longest first, and becomes
    /// its English with spaces around it ("膝が痛い" → " knee hurts ").
    static func translateUnspaced(_ text: String) -> String {
        guard text.unicodeScalars.contains(where: isUnspaced) else { return text }
        var out = text
        for (from, to) in unspacedPhrases where out.contains(from) {
            out = out.replacingOccurrences(of: from, with: " \(to) ")
        }
        return out
    }

    static func isUnspaced(_ scalar: Unicode.Scalar) -> Bool {
        switch scalar.value {
        case 0x3040...0x30FF, 0x3400...0x4DBF, 0x4E00...0x9FFF, 0xFF66...0xFF9F: true   // kana, kanji, half-width kana
        default: false
        }
    }

    static var unspacedPhrases: [(String, String)] {
        let (lexicon, generation) = TellLexiconStore.shared.state
        cacheLock.lock(); defer { cacheLock.unlock() }
        if let cached = unspacedCache, cached.generation == generation { return cached.phrases }
        var phrases: [(String, String)] = []
        for code in lexicon.languages.keys.sorted() {
            for (from, to) in lexicon.languages[code]?.phrases ?? [:] where from.unicodeScalars.contains(where: isUnspaced) {
                phrases.append((from, to))
            }
        }
        phrases.sort { $0.0.count != $1.0.count ? $0.0.count > $1.0.count : $0.0 < $1.0 }
        unspacedCache = (generation, phrases)
        return phrases
    }
    nonisolated(unsafe) private static var unspacedCache: (generation: Int, phrases: [(String, String)])?

    // MARK: Correcting

    static func fixWords(_ text: String) -> String {
        guard let regex = try? NSRegularExpression(pattern: #"[a-zäöüß][a-zäöüß/]*"#) else { return text }
        let ns = text as NSString
        var out = ""
        var cursor = 0
        // "Im Knie", "im Urlaub" is German, "im sick" is "I'm sick": the other words tell.
        let words = Set(TellParser.tokens(text))
        let german = !words.isDisjoint(with: ["ich", "mein", "meine", "der", "die", "das", "den", "dem", "nicht", "kein", "keine", "und", "ist", "beim", "tut", "habe", "hab", "bin", "wir", "schmerzen", "schmerz", "spiel", "urlaub", "knie",
                                              "gym", "fitnessstudio", "heute", "morgen", "gestern", "war", "nach", "noch"]) && words.isDisjoint(with: ["i", "my", "the", "at", "today", "so", "sick", "not", "tomorrow", "in"])
        // Names after "vs", "against", "gegen" stay as written ("vs. Westfield").
        var protectNext = 0
        for match in regex.matches(in: text, range: NSRange(location: 0, length: ns.length)) {
            out += ns.substring(with: NSRange(location: cursor, length: match.range.location - cursor))
            let word = ns.substring(with: match.range)
            if word == "im", german {
                out += word
            } else if protectNext > 0 {
                out += word
                protectNext -= 1
            } else {
                out += fix(word)
            }
            if ["vs", "against", "versus", "gegen", "vs."].contains(word) { protectNext = 3 }
            cursor = match.range.location + match.range.length
        }
        out += ns.substring(from: cursor)
        return out
    }

    /// One word, corrected when it is clearly a typo of a word the parser knows.
    static func fix(_ word: String) -> String {
        if let alias = aliases[word] ?? TellLexiconStore.shared.lexicon.aliases[word] { return alias }
        if word.contains("/") { return word }
        if vocabulary.contains(word) || isCommon(word) { return word }
        // "soooo", "tiiired": a run of three or more becomes two, then one.
        let two = collapse(word, keep: 2)
        if two != word, vocabulary.contains(two) || isCommon(two) { return two }
        let one = collapse(word, keep: 1)
        if one != word, vocabulary.contains(one) || isCommon(one) { return one }
        // German typed without umlauts: "muede" → "müde", "pruefung" → "prüfung", "fuss" → "fuß".
        for umlaut in umlautForms(two) where vocabulary.contains(umlaut) { return umlaut }
        let base = two
        guard base.count >= 4 else { return word }
        // A form of a known word ("drill" next to "drills", "lifted" next to "lift") is a real word: left alone.
        var forms = [base + "s", base + "es"]
        if base.hasSuffix("s") { forms.append(String(base.dropLast())) }
        if base.hasSuffix("es") { forms.append(String(base.dropLast(2))) }
        if base.hasSuffix("ed") { forms += [String(base.dropLast()), String(base.dropLast(2))] }
        if base.hasSuffix("ing") { forms += [String(base.dropLast(3)), String(base.dropLast(3)) + "e"] }
        for stem in forms where stem.count >= 3 && vocabulary.contains(stem) { return word }
        // The closest known word, when only one is that close.
        let chars = Array(base)
        var best: (word: String, distance: Int)?
        var tie = false
        for candidate in vocabulary {
            let length = max(candidate.count, chars.count)
            let limit = length >= 8 ? 2 : 1
            guard abs(candidate.count - chars.count) <= limit, candidate.first == chars.first || length >= 6 else { continue }
            let other = Array(candidate)
            let d = distance(chars, other, limit: limit)
            guard d <= limit else { continue }
            // Four letters: no swapped-out letter (gave/game, heat/head are real words); a missing,
            // extra or swapped letter is fine (knne, kene).
            if chars.count == 4 || other.count == 4, d == 1, chars.count == other.count, !isTransposition(chars, other) { continue }
            if let current = best {
                if d < current.distance { best = (candidate, d); tie = false } else if d == current.distance && candidate != current.word { tie = true }
            } else {
                best = (candidate, d)
            }
        }
        guard let best, !tie else { return word }
        return best.word
    }

    static func collapse(_ word: String, keep: Int) -> String {
        var out = ""
        var run = 0
        var previous: Character?
        for c in word {
            run = c == previous ? run + 1 : 1
            previous = c
            if run <= keep || (keep == 2 && run <= 2) { out.append(c) }
        }
        return keep == 1 ? String(out.reduce(into: [Character]()) { acc, c in if acc.last != c { acc.append(c) } }) : out
    }

    static func umlautForms(_ word: String) -> [String] {
        guard word.contains("ae") || word.contains("oe") || word.contains("ue") || word.contains("ss") else { return [] }
        let umlauts = word.replacingOccurrences(of: "ae", with: "ä").replacingOccurrences(of: "oe", with: "ö").replacingOccurrences(of: "ue", with: "ü")
        return [umlauts, umlauts.replacingOccurrences(of: "ss", with: "ß"), word.replacingOccurrences(of: "ss", with: "ß")]
    }

    static func isTransposition(_ a: [Character], _ b: [Character]) -> Bool {
        guard a.count == b.count else { return false }
        let diff = a.indices.filter { a[$0] != b[$0] }
        return diff.count == 2 && diff[1] == diff[0] + 1 && a[diff[0]] == b[diff[1]] && a[diff[1]] == b[diff[0]]
    }

    /// Optimal string alignment distance (Levenshtein plus swapped neighbours), stopping early past `limit`.
    static func distance(_ a: [Character], _ b: [Character], limit: Int) -> Int {
        if a == b { return 0 }
        let n = a.count, m = b.count
        if n == 0 || m == 0 { return max(n, m) }
        var before = [Int](repeating: 0, count: m + 1)
        var previous = Array(0...m)
        var current = [Int](repeating: 0, count: m + 1)
        for i in 1...n {
            current[0] = i
            var rowMin = current[0]
            for j in 1...m {
                let cost = a[i - 1] == b[j - 1] ? 0 : 1
                var value = min(previous[j] + 1, current[j - 1] + 1, previous[j - 1] + cost)
                if i > 1, j > 1, a[i - 1] == b[j - 2], a[i - 2] == b[j - 1] { value = min(value, before[j - 2] + 1) }
                current[j] = value
                rowMin = min(rowMin, value)
            }
            if rowMin > limit { return limit + 1 }
            before = previous
            previous = current
        }
        return previous[m]
    }

    // MARK: Number words

    static let numbers: [String: Int] = [
        "one": 1, "two": 2, "three": 3, "four": 4, "five": 5, "six": 6, "seven": 7, "eight": 8, "nine": 9, "ten": 10, "eleven": 11,
        "twelve": 12, "fifteen": 15, "twenty": 20, "thirty": 30, "forty": 40, "fifty": 50, "sixty": 60, "ninety": 90, "hundred": 100,
        "a couple of": 2, "a couple": 2, "a few": 3, "a hundred": 100, "a dozen": 12,
        "ein": 1, "eine": 1, "einen": 1, "zwei": 2, "drei": 3, "vier": 4, "fünf": 5, "sechs": 6, "sieben": 7, "acht": 8, "neun": 9,
        "zehn": 10, "zwölf": 12, "fünfzehn": 15, "zwanzig": 20, "dreißig": 30, "vierzig": 40, "fünfzig": 50, "sechzig": 60,
        "neunzig": 90, "hundert": 100, "ein paar": 3,
    ]

    /// "two days" → "2 days", "zwanzig Minuten" → "20 minuten", "fifty push-ups" → "50 push-ups". Only before a unit,
    /// so "one more" or "eine Woche" stay words ("for a week" is read as such).
    static func numberWords(_ text: String) -> String {
        let units = #"(days?|tagen?|tage|hours?|stunden?|minutes?|mins?|minuten|weeks|wochen|push-?ups?|liegestütze[n]?|reps|sets|times|mal|sprints|laps|km|miles?)"#
        var out = text
        for (word, value) in numbers.sorted(by: { $0.key.count > $1.key.count }) {
            let pattern = "\\b" + NSRegularExpression.escapedPattern(for: word) + "\\s+" + units + "\\b"
            guard let regex = try? NSRegularExpression(pattern: pattern) else { continue }
            let ns = out as NSString
            var result = ""
            var cursor = 0
            for match in regex.matches(in: out, range: NSRange(location: 0, length: ns.length)) {
                result += ns.substring(with: NSRange(location: cursor, length: match.range.location - cursor))
                let unit = ns.substring(with: match.range(at: 1))
                // "ein/eine/einen Tag" stays (a single day reads fine as it is).
                if value == 1 && ["ein", "eine", "einen"].contains(word) { result += ns.substring(with: match.range) } else { result += "\(value) \(unit)" }
                cursor = match.range.location + match.range.length
            }
            result += ns.substring(from: cursor)
            out = result
        }
        return out
    }
}

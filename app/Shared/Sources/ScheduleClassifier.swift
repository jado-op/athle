import Foundation

/// Reads an event's title (and categories) the way an athlete would.
/// Works for TeamSnap ("Game vs. Tigers", "Game at Lions", "Practice"),
/// Google/Apple calendars typed by coaches, and school calendars.
public enum ScheduleClassifier {
    private static let exam = ["exam", "exams", "midterm", "midterms", "final exam", "final exams", "finals week",
                               "klausur", "klausuren", "prüfung", "prüfungen", "abitur", "abi", "sat test", "act test", "psat",
                               "examen", "exámenes", "examens", "exame", "exames", "esame", "esami", "試験"]
    /// "Examen médico", "Esame del sangue": a doctor's appointment, never an exam week.
    private static let medical = ["médico", "médica", "medico", "medica", "médical", "médicale", "sangre", "sangue", "sang", "clínico", "clinico", "dental"]
    /// Only counted on a school calendar: on a team one "test" is usually a fitness test.
    private static let schoolOnlyExam = ["test", "tests", "quiz", "finals", "assessment"]
    private static let game = ["game", "games", "match", "matches", "vs", "v", "meet", "tournament", "tourney",
                               "invitational", "race", "regatta", "championship", "championships", "playoff", "playoffs",
                               "scrimmage", "jamboree", "bout", "dual", "derby", "cup", "final", "semifinal", "quarterfinal",
                               "spiel", "heimspiel", "auswärtsspiel", "turnier", "wettkampf", "punktspiel", "pokal",
                               "partido", "torneo", "competición", "campeonato", "tournoi", "compétition", "championnat",
                               "jogo", "torneio", "competição", "partita", "gara", "campionato", "試合", "大会", "レース"]
    private static let practice = ["practice", "practise", "training", "workout", "conditioning", "lift",
                                   "lifting", "weights", "film", "walkthrough", "walk-through", "session", "drills",
                                   "trainingseinheit", "übungseinheit", "entrenamiento", "entreno", "entraînement", "entrainement",
                                   "treino", "allenamento", "練習", "トレーニング"]
    private static let easyRun = ["continua", "contínua", "suave", "leve", "regenerativa", "ligera", "fácil", "intervalada", "matinal"]
    private static let cancelled = ["cancelled", "canceled", "cancel", "called off", "postponed", "abgesagt", "fällt aus", "ausfall",
                                    "cancelado", "cancelada", "suspendido", "suspendida", "aplazado", "aplazada", "annulé", "annulée", "reporté", "reportée",
                                    "adiado", "adiada", "annullato", "annullata", "rinviato", "rinviata", "中止", "延期"]
    private static let tournament = ["tournament", "tourney", "invitational", "jamboree", "championships", "turnier", "cup",
                                     "torneo", "tournoi", "torneio", "campeonato", "championnat", "campionato", "大会"]
    private static let meet = ["meet", "race", "regatta", "wettkampf", "dual", "relays",
                               "carrera", "corrida", "gara", "competición", "compétition", "competição", "レース"]

    public static func kind(title: String, categories: String? = nil, schoolCalendar: Bool) -> ScheduleEvent.Kind {
        let text = "\(title) \(categories ?? "")"
        if contains(text, any: exam) && !contains(text, any: medical) || (schoolCalendar && contains(text, any: schoolOnlyExam)) { return .exam }
        if schoolCalendar { return .other }
        if contains(text, any: game) { return .game }
        if contains(text, any: practice) { return .practice }
        // Spanish and Portuguese for both a race and running: "Entrenamiento de carrera" is practice, "Carrera suave" a run.
        if contains(title, any: ["carrera", "corrida"]), !contains(title, any: easyRun) { return .game }
        // "Tigers @ Lions"
        if title.contains("@") { return .game }
        return .other
    }

    public static func isCancelled(title: String, status: String?) -> Bool {
        status?.uppercased() == "CANCELLED" || contains(title, any: cancelled)
    }

    /// "@ Lions", "Game at Lions", "Away", "(A)", "auswärts" — unless it
    /// also says home.
    public static func isAway(title: String) -> Bool {
        let lower = title.lowercased()
        let away = hasAt(title) || contains(lower, any: ["away", "auswärts", "auswärtsspiel", "visitante", "extérieur", "trasferta", "アウェイ", "アウェー"]) || lower.contains("(a)")
        let home = contains(lower, any: ["home", "heim", "heimspiel"]) || lower.contains("(h)")
        return away && !home
    }

    /// How hard a practice will be, from its calendar title: "Scrimmage",
    /// "Conditioning", "Fitness test" → hard; "Walkthrough", "Film", "Recovery",
    /// "Shootaround" → light; anything else says nothing (nil).
    public static func practiceCharacter(title: String) -> Bool? {
        if contains(title, any: ["walkthrough", "walk-through", "walk through", "film", "video session", "recovery", "regeneration",
                                 "shootaround", "shoot around", "light practice", "mobility", "stretching", "taper", "lockerer", "auslaufen"]) { return false }
        if contains(title, any: ["scrimmage", "conditioning", "fitness test", "beep test", "tryout", "tryouts", "sprints", "hell week",
                                 "two-a-days", "two a days", "testing", "game sim", "intrasquad", "trainingsspiel", "konditionstraining", "leistungstest"]) { return true }
        return nil
    }

    public static func competitionKind(title: String) -> String {
        if contains(title, any: tournament) { return "TOURNAMENT" }
        if contains(title, any: meet) { return "MEET" }
        return "GAME"
    }

    /// "@" anywhere, or the word "at" (as in "Game at Lions").
    private static func hasAt(_ title: String) -> Bool {
        // B166: "Game at 5 PM", "at 17:30", "at noon", "at home" name a time or place, not an away game.
        let stripped = title.replacingOccurrences(
            of: #"(?:\bat|@)\s*(?:\d{1,2}(?:[:.]\d{2})?\s*(?:am|pm)?\b|noon\b|midnight\b|home\b)"#,
            with: " ", options: [.regularExpression, .caseInsensitive])
        return stripped.contains("@") || contains(stripped, any: ["at"])
    }

    /// Whole-word (or whole-phrase) match, case-insensitive; punctuation
    /// counts as a space ("vs." matches "vs").
    static func contains(_ text: String, any words: [String]) -> Bool {
        var normalized = " "
        for char in text.lowercased() { normalized.append(char.isLetter || char.isNumber || char == "-" ? char : " ") }
        normalized.append(" ")
        while normalized.contains("  ") { normalized = normalized.replacingOccurrences(of: "  ", with: " ") }
        // Japanese writes no spaces between words.
        return words.contains { word in
            word.unicodeScalars.contains { $0.value >= 0x3040 } ? normalized.contains(word) : normalized.contains(" \(word.lowercased()) ")
        }
    }
}

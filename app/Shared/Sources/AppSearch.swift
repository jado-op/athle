import SwiftUI

/// Which sports' drills an athlete sees anywhere in the app. Free covers one
/// sport: only the active sport's drills (plus general exercises) — other
/// sports' drills stay hidden until the athlete switches. Pro sees the drills
/// of every sport they play. Never a sport they don't play.
enum SportVisibility {
    struct Sport: Equatable, Sendable {
        let slug: String
        let position: String?
        let format: String?
    }

    static func sports(active: Sport?, all: [Sport], isPro: Bool) -> [Sport] {
        guard isPro else { return active.map { [$0] } ?? [] }
        return all.isEmpty ? (active.map { [$0] } ?? []) : all
    }

    /// A general exercise, or a drill that fits one of the visible sports
    /// (and that sport's position and format).
    static func isVisible(_ item: CatalogueItem, sports: [Sport]) -> Bool {
        if item.itemSportSlug == nil, item.positions == nil, item.formats == nil { return true }
        return sports.contains { item.fits(sport: $0.slug, position: $0.position, format: $0.format) }
    }

    @MainActor
    static func sports(for athlete: Athlete) -> [Sport] {
        let sport = { (s: AthleteSport) in Sport(slug: s.sportSlug, position: s.positionSlug, format: s.formatSlug) }
        return sports(active: athlete.activeSport.map(sport), all: athlete.sortedSports.map(sport), isPro: ProAccess.isPro)
    }
}

/// Where a search result goes.
enum AppSearchTarget: Hashable {
    // Home
    case checkIn, logWorkout, addGame, history, dayStatus, schedule, reflection, safety, mentalSkills, tests
    case competitions, gamePrep, seasonReview, practiceLog
    // Sections
    case tab(AppTab)
    // Settings and tools (Me, Workout, Campus)
    case sports, season, equipment, experience, name, checkIns, exerciseProgress, dataExport
    case reminders, health, help, team, coach, parent, goals, trends, library, sportGuide
    case upgrade, support
    /// A row of Settings (F230): the raw value of `MeSettingsView.Row`; search scrolls to it.
    case settings(String)
    case skillPlans, planSettings, newWorkout, addWithCode, addTraining, calendars
    case sportPosition
    case skill(String)
    case link(String)
    // Content
    case workoutMode(WorkoutMode)
    case gymDay(Int)
    case myWorkout(UUID)
    case lesson(String)
}

struct AppSearchEntry: Identifiable {
    enum Section: String, CaseIterable {
        case functions = "In the app"
        case skills = "Skill plans"
        case workouts = "Workouts"
        case lessons = "Short lessons"
    }

    let id: String
    let section: Section
    let title: String
    let detail: String
    let systemImage: String
    let keywords: [String]
    let target: AppSearchTarget

    /// The words searched (F333): the title and detail as shown (translated) and in English, the keywords in English and in the
    /// athlete's language (`Search words: <title>` in the l10n files), and the names from before the renames.
    var fields: [FuzzySearch.Field] {
        let shownTitle = AppLanguage.t(title)
        let shownDetail = AppLanguage.t(detail)
        var titles = [title]
        if shownTitle != title { titles.append(shownTitle) }
        var details = [detail]
        if shownDetail != detail { details.append(shownDetail) }
        var words = keywords + MeLogic.oldNames(for: title)
        let key = "Search words: " + title
        let local = AppLanguage.t(key)
        if local != key { words.append(local) }
        return [FuzzySearch.Field(titles, weight: 3), FuzzySearch.Field(words, weight: 1.5), FuzzySearch.Field(details, weight: 1, fuzzy: false)]
    }
}

enum AppSearch {
    private static func function(_ title: String, _ detail: String, _ icon: String, _ keywords: [String], _ target: AppSearchTarget) -> AppSearchEntry {
        AppSearchEntry(id: "fn." + title, section: .functions, title: title, detail: detail, systemImage: icon, keywords: keywords, target: target)
    }

    /// Everything the app can do, in the words athletes use for it.
    static var functions: [AppSearchEntry] { [
        function("Morning check-in", "Sleep, energy, soreness, pain, mood", "sun.max.fill", ["readiness", "sleep", "energy", "sore", "soreness", "pain", "mood", "stress", "morning"], .checkIn),
        function("Log a workout", "Tell ATHLE what you did", "plus.circle.fill", ["log", "record", "track", "sets", "reps", "weights", "start", "workout"], .logWorkout),
        function("Log practice", "How practice went, effort and mood", "person.3.fill", ["practice", "team", "training", "effort", "mood", "log"], .practiceLog),
        function("Add a game", "Games, tournaments and meets", "sportscourt.fill", ["add game", "match", "tournament", "meet", "race", "event"], .addGame),
        function("Competitions", "Your next game, results and record", "trophy.fill", ["competition", "competitions", "games", "results", "record", "score", "chance"], .competitions),
        function("Past workouts", "Training History", "clock.arrow.circlepath", ["history", "past", "logged", "sessions", "training history"], .history),
        function("Kind of day", "Normal, sick, travel, holiday", "calendar.day.timeline.left", ["sick", "ill", "travel", "holiday", "vacation", "rest", "status", "day"], .dayStatus),
        function("Practice days", "Practice days and times", "calendar.badge.clock", ["schedule", "practice", "practice days", "times", "days", "calendar", "team"], .schedule),
        function("Evening reflection", "How today went", "moon.stars.fill", ["reflect", "reflection", "evening", "journal", "diary", "went well"], .reflection),
        function("Something hurts", "Say where, and see what to do", "bandage.fill", ["hurts", "hurt", "pain", "sore", "ache", "knee", "ankle", "back", "head", "shoulder", "hip", "wrist", "elbow", "neck", "foot", "hamstring", "injury"], .safety),
        function("Safety & help", "Pain, head injury, illness, who to call", "cross.case.fill", ["safety", "injury", "concussion", "doctor", "sick", "emergency"], .safety),
        function("Mental skills", "Confidence, focus, talking it through", "brain.head.profile", ["mindset", "mental", "confidence", "focus", "pressure", "self-talk", "talk to coach"], .mentalSkills),
        function("Game prep", "Breathing and visualization before a game", "wind", ["breathing", "breathe", "calm", "relax", "nerves", "anxiety", "visualize", "visualization", "imagery", "routine"], .gamePrep),
        function("Tests", "Sprint, jump and other benchmarks", "stopwatch.fill", ["test", "benchmark", "sprint", "jump", "speed", "measure", "personal best", "pb"], .tests),
        function("Home", "Today at a glance", "house.fill", ["home", "today", "overview"], .tab(.today)),
        function("Short lessons", "100 quick lessons on training, sleep and mind", "graduationcap.fill", ["campus", "learn", "lessons", "school", "course"], .tab(.campus)),
        function(MeAreaWords.body, "Your digital twin, your body today and what it learned", "figure.stand.line.dotted.figure.stand", ["academy", "twin", "digital twin", "insights", "briefings", "personal best", "pr", "performances"], .tab(.academy)),
        function("Need to talk to someone?", "A helpline for your country", "bubble.left.and.bubble.right.fill", ["talk", "helpline", "crisis", "kummer", "someone to talk to"], .support),
        function("Workout", "After practice, gym day, mobility, travel", "figure.strengthtraining.traditional", ["workout", "train", "gym", "plan", "exercise"], .tab(.workout)),
        function("Training calendar", "Calendar, practice log and history", "calendar", ["progress", "calendar", "week", "month", "stats"], .tab(.progress)),
        function("Me", "Your profile and what your plan uses", "person.fill", ["me", "profile"], .tab(.me)),
        function("Sports", "Switch, change or add a sport", "sportscourt.fill", ["sport", "sports", "position", "switch", "change", "add"], .sports),
        function("Season dates", "When your season starts and ends", "calendar", ["season", "dates", "off-season", "in-season", "preseason"], .season),
        function("Equipment", "What you can train with", "dumbbell.fill", ["equipment", "gym", "weights", "dumbbells", "bands", "bodyweight", "barbell"], .equipment),
        function("Gym experience", "How long you have done strength training", "figure.strengthtraining.traditional", ["experience", "training experience", "level", "beginner", "advanced", "lifting", "coach", "supervised", "supervision"], .experience),
        function("Your name", "How the app greets you", "person.text.rectangle", ["name", "profile"], .name),
        function("Goals", "What you want to get better at", "target", ["goals", "improve", "weakness", "struggles", "development"], .goals),
        function("Exercises", "Every exercise and drill, with how it looks", "books.vertical.fill", ["library", "exercises", "drills", "catalogue", "browse", "how to"], .library),
        function("Sport guide", "Know your sport and position", "book.fill", ["guide", "rules", "position", "sport", "know"], .sportGuide),
        function("Trends", "Sleep, load and the last 30 days", "chart.xyaxis.line", ["trends", "charts", "sleep", "load", "graph", "30 days", "month"], .trends),
        function("Exercise progress", "Charts for every exercise", "chart.line.uptrend.xyaxis", ["progress", "charts", "strength", "weights", "exercise"], .exerciseProgress),
        function("Past check-ins", "Every morning check-in", "sun.max.fill", ["check-ins", "history", "sleep", "readiness"], .checkIns),
        function("Season review", "Your season, a PDF report, recruiting profile", "flag.checkered", ["season review", "season", "report", "pdf", "recruiting", "college", "review"], .seasonReview),
        function("Export my data", "Your data as a file you own", "square.and.arrow.up", ["export", "data", "download", "json", "backup"], .settings("export")),
        function("Reminders", "Check-in, reflection and bedtime reminders", "bell.fill", ["reminders", "notifications", "alerts", "bedtime"], .settings("reminders")),
        function("Watch & Health", "Sleep, heart rate and workouts", "heart.fill", ["health", "apple health", "healthkit", "heart rate", "watch", "sleep"], .health),
        function("My team", "Join your team with a code", "person.3.fill", ["team", "join", "code", "teammates"], .team),
        function("I'm a coach", "Teams, athletes, assignments", "person.2.badge.gearshape.fill", ["coach", "coach mode", "team", "athletes", "assign"], .settings("coach")),
        function("For parents", "A weekly summary for parents", "house.fill", ["parent", "parents", "family", "summary", "parent summary", "weekly"], .parent),
        function("Help & app tour", "How the app works", "questionmark.circle.fill", ["help", "tour", "faq", "support", "how"], .help),
        function("ATHLE Pro", "What Pro adds", "star.fill", ["pro", "upgrade", "subscription", "premium", "pay"], .upgrade),
        function("Skill plans", "A dated plan to get better at one skill", "scope", ["skill", "skills", "improve", "get better", "technique", "plan", "block"], .skillPlans),
        function("Plan settings", "Gym days per week and session length", "slider.horizontal.3", ["plan settings", "days per week", "sessions", "how long", "minutes", "free time", "schedule"], .planSettings),
        function("New workout", "Build your own workout", "plus.rectangle.on.rectangle", ["new workout", "create", "my workout", "own", "custom", "build"], .newWorkout),
        function("Add a workout with a code", "From a teammate or coach", "qrcode.viewfinder", ["code", "qr", "import", "shared", "share", "teammate"], .addWithCode),
        function("Share a workout", "Send one of your workouts with a code", "square.and.arrow.up", ["share", "send", "code", "qr", "friend"], .tab(.workout)),
        function("Add a training", "Tell ATHLE about an extra session", "plus.circle", ["extra", "training", "session", "team", "add"], .addTraining),
        function("Team & school calendars", "Connect TeamSnap, Google or Apple", "link", ["calendar", "teamsnap", "google", "apple", "school", "sync", "import", "exams"], .calendars),
        function("Sport & position", "Your sport, position and format", "sportscourt.fill", ["position", "role", "format", "sport", "goalkeeper"], .sportPosition),
        function("Units", "kg or lb", "scalemass", ["units", "weight", "weight units", "kg", "lb", "pounds", "kilograms", "metric", "imperial"], .settings("units")),
        function("Language", "The language of the app", "globe", ["language", "sprache", "english", "german", "spanish", "french", "italian", "japanese", "portuguese"], .settings("language")),
        function("Dark mode", "Light or dark", "moon.fill", ["dark", "light", "look", "appearance", "night"], .settings("look")),
        function("Detail", "Short or Full: how many numbers you see", "text.alignleft", ["detail", "short", "full", "numbers", "explanations"], .settings("detail")),
        function("Winter icon", "The snow icon from December to February", "snowflake", ["winter", "icon", "snow"], .settings("winter")),
        function("Backup", "Whether your data is saved online", "icloud.fill", ["backup", "saved", "upload", "sync", "cloud"], .settings("backup")),
        function("Shared workouts", "Stop sharing a workout code", "qrcode", ["shared", "sharing", "code", "stop sharing"], .settings("shared")),
        function("Start Campus over", "Forget the lessons you have learned", "arrow.counterclockwise", ["campus", "reset", "start over", "lessons"], .settings("campus")),
        function("Review lessons", "Questions from lessons that are due", "arrow.triangle.2.circlepath", ["review", "quiz", "questions", "repeat", "remember"], .tab(.campus)),
        function("Know your position", "Your job on the field", "person.fill.viewfinder", ["position", "role", "job", "tactics"], .sportGuide),
        function("Log out", "Back up and sign out", "rectangle.portrait.and.arrow.right", ["log out", "sign out", "logout"], .settings("logOut")),
        function("Delete account", "Remove everything for good", "trash", ["delete", "account", "remove", "erase"], .settings("delete")),
        function("Settings", "Reminders, units, language, your data and account", "gearshape.fill", ["settings", "preferences", "account"], .settings("reminders")),
        function("Privacy policy", "How your data is handled", "hand.raised.fill", ["privacy", "data", "policy"], .link("privacy")),
        function("Terms of use", "The app's terms", "doc.text.fill", ["terms", "conditions", "legal"], .link("terms")),
        function("Contact us", "Get help from us", "envelope.fill", ["support", "contact", "email", "bug", "problem"], .link("support")),
    ] }

    /// The active sport's skills, each opening its skill plan.
    static func skills(_ sport: SportInfo?) -> [AppSearchEntry] {
        (sport?.skills ?? []).map { skill in
            AppSearchEntry(id: "skill.\(skill.slug)", section: .skills, title: skill.name, detail: tr("Skill plan · \(sport?.name ?? "")"),
                           systemImage: "scope", keywords: ["skill", "improve", "plan", "get better"], target: .skill(skill.slug))
        }
    }

    static func workoutModes() -> [AppSearchEntry] {
        let modes: [(mode: WorkoutMode, icon: String, detail: String, keywords: [String])] = [
            (.afterPractice, "bolt.fill", "Short strength and injury prevention", ["after practice", "short", "strength", "prevention"]),
            (.gymDay, "dumbbell.fill", "Your main strength and power session", ["gym", "strength", "power", "weights", "lifting"]),
            (.mobility, "figure.flexibility", "Mobility, stretching and breathing", ["mobility", "stretch", "stretching", "warm-up", "movement prep", "flexibility", "yoga"]),
            (.travel, "suitcase.fill", "No equipment, anywhere", ["travel", "hotel", "home", "bodyweight", "no equipment"]),
        ]
        return modes.map { entry in
            AppSearchEntry(id: "mode.\(entry.mode.rawValue)", section: .workouts, title: entry.mode.title, detail: entry.detail,
                           systemImage: entry.icon, keywords: entry.keywords + ["workout", "train"], target: .workoutMode(entry.mode))
        }
    }

    static func gymDays(_ week: GeneratedWeek?) -> [AppSearchEntry] {
        (week?.sessions ?? []).enumerated().map { index, session in
            AppSearchEntry(id: "gym.\(index)", section: .workouts, title: tr("Gym day \(index + 1): \(session.title)"),
                           detail: session.knownMinutes.map { tr("\(session.date.formatted(.dateTime.weekday(.wide))) · \($0) min") }
                               ?? session.date.formatted(.dateTime.weekday(.wide)),
                           systemImage: "dumbbell.fill", keywords: ["gym", "plan", "week", "session"], target: .gymDay(index))
        }
    }

    static func myWorkouts(_ workouts: [CustomWorkout]) -> [AppSearchEntry] {
        workouts.map { workout in
            AppSearchEntry(id: "mine.\(workout.id)", section: .workouts, title: workout.title, detail: tr("Your workout · \(workout.items.count) exercises"),
                           systemImage: "star.fill", keywords: ["my workout", "own", "custom", "saved"], target: .myWorkout(workout.id))
        }
    }

    /// Every lesson (B141): Campus lists and opens them all, so search finds them all.
    static func lessons(learned: Set<String>) -> [AppSearchEntry] {
        campusTopics.flatMap { topic in
            topic.lessons.enumerated().compactMap { _, lesson -> AppSearchEntry? in
                let done = learned.contains(lesson.id)
                return AppSearchEntry(id: "lesson.\(lesson.id)", section: .lessons, title: lesson.title,
                                      detail: done ? tr("\(topic.title) · \(lesson.minutes) min · done") : tr("\(topic.title) · \(lesson.minutes) min"),
                                      systemImage: "graduationcap.fill", keywords: [topic.title, topic.subtitle], target: .lesson(lesson.id))
            }
        }
    }

    static func rank(_ entries: [AppSearchEntry], query: String) -> [AppSearchEntry] {
        FuzzySearch.rank(entries, query: query) { $0.fields }
    }

    /// Body words put "Something hurts" first (F333); never more than 4 app rows, then the rest in their order.
    static func results(_ entries: [AppSearchEntry], query: String) -> [AppSearchEntry] {
        var ranked = rank(entries, query: query)
        var bodyWords: Set<String> = ["knee", "ankle", "back", "head", "hurts", "hurt", "pain", "sore", "shoulder", "hip", "wrist", "elbow", "neck", "foot"]
        // The same words in the athlete's language (the l10n line for this entry); short ones like "tut" say nothing alone.
        let localKey = "Search words: Something hurts"
        let local = AppLanguage.t(localKey)
        if local != localKey { bodyWords.formUnion(FuzzySearch.words(local).filter { $0.count > 3 || AppLanguage.current == "ja" }) }
        if FuzzySearch.words(query).contains(where: bodyWords.contains),
           let index = ranked.firstIndex(where: { $0.id == "fn.Something hurts" }), index > 0 {
            ranked.insert(ranked.remove(at: index), at: 0)
        }
        var apps = 0
        return ranked.filter { entry in
            guard entry.section == .functions else { return true }
            apps += 1
            return apps <= 4
        }
    }

    // MARK: Empty page

    private static let recentKey = "search.recent"

    /// The last picks, newest first (ids; kept on this phone only).
    static var recentIDs: [String] { UserDefaults.standard.stringArray(forKey: recentKey) ?? [] }

    static func didPick(_ entry: AppSearchEntry) {
        UserDefaults.standard.set(MeLogic.remember(entry.id, in: recentIDs), forKey: recentKey)
    }

    /// What the empty search shows: the last 3 picks, and before first use five plain entries. Nothing here claims "Popular".
    static func emptyPage(_ entries: [AppSearchEntry]) -> [AppSearchEntry] {
        let byID = Dictionary(entries.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let recent = recentIDs.compactMap { byID[$0] }
        if !recent.isEmpty { return Array(recent.prefix(3)) }
        return ["Something hurts", "Add a game", "Practice days", "Past workouts", "Exercises"].compactMap { byID["fn." + $0] }
    }
}

/// Opening a Campus lesson from outside Campus (the search on Home).
@MainActor
@Observable
final class CampusLaunch {
    static let shared = CampusLaunch()
    var pendingLessonID: String?
    private init() {}
}

/// Home → search: every function, workout, lesson and exercise the athlete
/// has right now. Exercises follow `SportVisibility` (free: the active
/// sport's drills only).
struct AppSearchSheet: View {
    let entries: [AppSearchEntry]
    let exercises: [CatalogueItem]
    /// A miss can go to Tell ATHLE with the words filled in; nil = the page has no such door yet.
    var onTell: ((String) -> Void)? = nil
    let onPick: (AppSearchTarget) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @FocusState private var focused: Bool

    private var trimmed: String { query.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var hits: [AppSearchEntry] { trimmed.isEmpty ? [] : AppSearch.results(entries, query: trimmed) }
    private var exerciseHits: [CatalogueItem] {
        trimmed.isEmpty ? [] : Array(CatalogueSearch.rank(exercises, query: trimmed).prefix(30))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.xl) {
                    field
                    if trimmed.isEmpty {
                        suggestions
                    } else if hits.isEmpty && exerciseHits.isEmpty {
                        EmptyNote(systemImage: "magnifyingglass", title: tr("Nothing found for \"\(trimmed)\"."))
                            .padding(.top, Space.xs)
                        if let onTell {
                            Button("Tell ATHLE") { onTell(trimmed) }
                                .buttonStyle(.secondary)
                        }
                    } else {
                        // The app's own places first, then exercises, then lessons (F333).
                        ForEach(AppSearchEntry.Section.allCases.filter { $0 != .lessons }, id: \.self) { section in
                            sectionRows(section)
                        }
                        if !exerciseHits.isEmpty {
                            group("Exercises & drills") {
                                ForEach(Array(exerciseHits.enumerated()), id: \.element.slug) { index, item in
                                    NavigationLink {
                                        ItemDetailView(item: item)
                                    } label: {
                                        LibraryRow(item: item)
                                    }
                                    .buttonStyle(.pressable)
                                    if index < exerciseHits.count - 1 { rule }
                                }
                            }
                        }
                        sectionRows(.lessons)
                    }
                }
                .padding(.horizontal, Layout.page)
                .padding(.top, Space.s)
                .padding(.bottom, Space.xl)
            }
            .scrollDismissesKeyboard(.interactively)
            .appScreen()
            .sheetBar(onClose: { dismiss() })
            .onAppear { focused = true }
        }
    }

    private var field: some View {
        HStack(spacing: Space.s) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(AppTheme.secondaryText)
                .accessibilityHidden(true)
            TextField("Search ATHLE", text: $query)
                .font(.body)
                .foregroundStyle(AppTheme.ink)
                .focused($focused)
                .submitLabel(.search)
                .autocorrectionDisabled()
            if !query.isEmpty {
                Button { query = "" } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(AppTheme.secondaryText)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.pressable)
                .accessibilityLabel("Clear search")
            }
        }
        .padding(.leading, Layout.tile)
        .padding(.trailing, Space.xxs)
        .frame(minHeight: 52)
        // The field look (`fieldSurface`) without its padding: the clear button already fills the height.
        .background(AppTheme.glass, in: RoundedRectangle(cornerRadius: Radius.control, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: Radius.control, style: .continuous)
                .strokeBorder(AppTheme.glassEdge, lineWidth: 1)
        }
    }

    /// Where a row's text starts in `ListRow` (its 28 pt glyph column + its 14 pt gap): dividers start there.
    private let rowTextInset: CGFloat = 28 + Space.m

    /// A hairline between rows inside a glass card.
    private var rule: some View {
        Rectangle().fill(AppTheme.hairline).frame(height: 1)
    }

    @ViewBuilder private func sectionRows(_ section: AppSearchEntry.Section) -> some View {
        let rows = Array(hits.filter { $0.section == section }.prefix(8))
        if !rows.isEmpty { group(section.rawValue) { list(rows) } }
    }

    private func list(_ rows: [AppSearchEntry]) -> some View {
        ForEach(Array(rows.enumerated()), id: \.element.id) { index, entry in
            entryRow(entry)
            if index < rows.count - 1 { rule.padding(.leading, rowTextInset) }
        }
    }

    /// Before typing: the last three picks, on the first visit five plain entries.
    private var suggestions: some View {
        group("What are you looking for?") { list(AppSearch.emptyPage(entries)) }
    }

    private func group<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Text(title)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(AppTheme.secondaryText)
                .accessibilityAddTraits(.isHeader)
            // Rows carry their own vertical room (ListRow, 56 pt), so the card adds the tile inset only at the sides.
            VStack(spacing: 0) { content() }
                .padding(.horizontal, Layout.tile)
                .padding(.vertical, Space.xs)
                .glassSurface()
        }
    }

    private func entryRow(_ entry: AppSearchEntry) -> some View {
        Button {
            AppSearch.didPick(entry)
            onPick(entry.target)
        } label: {
            ListRow(systemImage: entry.systemImage, color: AppTheme.secondaryText, title: entry.title, detail: entry.detail)
                .contentShape(Rectangle())
        }
        .buttonStyle(.pressable)
    }
}

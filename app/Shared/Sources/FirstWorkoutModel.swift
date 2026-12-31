import SwiftData
import SwiftUI

/// What stands behind "Your first workout": waits for the exercises, builds the plan and reads what today is. Both setups show
/// it (`SetupFirstWorkoutPage`, `LivingPlanPage`), so neither has a second way to decide the first recommendation.
///
/// The workout, its minutes and the weekday come from the saved plan (`TodayEngine.todaysPick`, `PlanStore`): the same ones
/// Home shows afterwards.
@MainActor
@Observable
final class FirstWorkoutModel {
    let athlete: Athlete
    let place: SetupPlace
    let language: SportLanguage

    private(set) var page: FirstWorkoutPage?
    private(set) var catalogue: Catalogue?
    private(set) var workout: (mode: WorkoutMode, session: GeneratedSession)?
    private(set) var easy: GeneratedSession?
    private(set) var progress = 0.1
    var launch: LiveSessionLaunch?

    /// How long the page waits for the exercises before it uses the ones inside the app.
    private static let longestWait = 5.0

    init(athlete: Athlete, place: SetupPlace, language: SportLanguage) {
        self.athlete = athlete
        self.place = place
        self.language = language
    }

    /// Everything from the wait to the finished page. False: somebody already trained here, Home carries on.
    func load(_ context: ModelContext) async -> Bool {
        guard page == nil else { return true }
        // Closed during the first workout, or an old account came back while joining a team.
        guard athlete.sessions.isEmpty else { return false }
        await waitForLibrary()
        guard !Task.isCancelled else { return true }
        withAnimation(.easeOut(duration: 0.2)) { progress = 1 }
        read()
        await switchToLibrary(context)
        return true
    }

    private var libraryFile: URL { AppConfig.packsDirectory().appendingPathComponent("core.json") }
    private var libraryIsHere: Bool { FileManager.default.fileExists(atPath: libraryFile.path) }

    /// The bar follows the wait for the library, the only part that takes time.
    private func waitForLibrary() async {
        let steps = Int(Self.longestWait / 0.25)
        for step in 0..<steps {
            if libraryIsHere || Task.isCancelled { return }
            withAnimation(.linear(duration: 0.25)) { progress = 0.1 + 0.8 * Double(step + 1) / Double(steps) }
            try? await Task.sleep(for: .milliseconds(250))
        }
    }

    /// Started without internet and it came back: the page becomes the real one, unless a workout is open. The setup's own
    /// download has given up by then, so this asks again.
    private func switchToLibrary(_ context: ModelContext) async {
        guard !libraryIsHere else { return }
        for attempt in 0..<120 {
            try? await Task.sleep(for: .seconds(2))
            if Task.isCancelled { return }
            if attempt % 5 == 4, !libraryIsHere {
                await SportPackInstaller.install(slug: athlete.activeSport?.sportSlug ?? "core", context: context)
                if Task.isCancelled { return }
            }
            if libraryIsHere {
                if launch == nil { read() }
                return
            }
        }
    }

    // MARK: What today is

    func read() {
        let calendar = Calendar.current, now = Date.now
        let offline = BuiltInPack.installIfNeeded(in: AppConfig.packsDirectory())
        let catalogue = CatalogueLoader.load(from: AppConfig.packsDirectory())
        PlanStore.shared.rebuild(for: athlete, announce: false)

        var facts = FirstWorkoutPage.Facts(hour: calendar.component(.hour, from: now), experience: TodayEngine.experience(of: athlete), place: place)
        facts.offline = offline
        facts.gameDayTitle = SetupWeek.eventDay(language)
        facts.gameTomorrowTitle = SetupWeek.eventTomorrow(language)
        facts.gameToday = TodayEngine.gameOn(athlete, date: now)
        facts.gameTomorrow = calendar.date(byAdding: .day, value: 1, to: now).map { TodayEngine.gameOn(athlete, date: $0) } ?? false
        facts.saysTraining = language.practice == "training"
        facts.hurts = !TodaysPain.areas(now: now).isEmpty
        facts.cantTrain = BusyDays.contains(now)
        facts.practiceToday = PracticeSchedule.hasPractice(on: now)

        let pick = training(catalogue)
        workout = pick
        if let pick {
            facts.workout = .init(title: pick.session.title, minutes: pick.session.estimatedMinutes, rightHere: isRightHere(pick.session))
            // The other length, built for real: its minutes are the engine's own.
            let other = alternative(isRightHere(pick.session) ? .gym : .here, catalogue)
            facts.otherMinutes = other.flatMap { $0.estimatedMinutes == pick.session.estimatedMinutes ? nil : $0.estimatedMinutes }
        }
        // The week may already show easy movement for today: then that one is offered, with the same minutes.
        easy = TodayEngine.trainingHold()?.allowsGentle == false ? nil
            : todaysEasyPick(catalogue) ?? TodayEngine.workout(.mobility, athlete: athlete, sessions: athlete.sessions, catalogue: catalogue,
                                  context: TodayEngine.modeContext(athlete, catalogue: catalogue), plannedGymDay: false)
        facts.easyMinutes = easy?.estimatedMinutes
        facts.next = nextWorkout(after: now, calendar)
        self.catalogue = catalogue
        page = FirstWorkoutPage.decide(facts)
    }

    /// Today's pick when it is training, the warm-up on the day before a game included: Home shows the same one. Easy movement and rest have their own words on this page.
    private func training(_ catalogue: Catalogue) -> (mode: WorkoutMode, session: GeneratedSession)? {
        guard let pick = TodayEngine.todaysPick(athlete: athlete, week: PlanStore.shared.thisWeek, catalogue: catalogue),
              !pick.session.items.isEmpty else { return nil }
        switch pick.session.decision?.sessionType {
        case .mobility?, .recovery?, .rest?: return nil
        default: return pick
        }
    }

    /// Today's pick when it is easy movement or stretching.
    private func todaysEasyPick(_ catalogue: Catalogue) -> GeneratedSession? {
        guard let pick = TodayEngine.todaysPick(athlete: athlete, week: PlanStore.shared.thisWeek, catalogue: catalogue)?.session,
              !pick.items.isEmpty, pick.decision?.sessionType == .mobility || pick.decision?.sessionType == .recovery else { return nil }
        return pick
    }

    func isRightHere(_ session: GeneratedSession) -> Bool { session.decision?.starts(.rightHere) ?? false }

    /// The same day in the other place, without leaving a trace.
    private func alternative(_ place: RightHereStore.Place, _ catalogue: Catalogue) -> GeneratedSession? {
        let day = DayKey.of(.now)
        let before = RightHereStore.place(on: day)
        RightHereStore.set(place, on: day)
        defer { RightHereStore.set(before, on: day) }
        return training(catalogue)?.session
    }

    private func nextWorkout(after now: Date, _ calendar: Calendar) -> (day: String, title: String)? {
        for offset in 1...7 {
            guard let date = calendar.date(byAdding: .day, value: offset, to: now) else { continue }
            if let session = PlanStore.shared.planned(on: date), !TodayEngine.gameOn(athlete, date: date) {
                // In a week it is the same weekday as today: with its date, or it would read as today.
                return (offset == 7 ? TimeText.formatted(date, template: "EEEEdMMM", calendar: calendar) : TimeText.weekday(date), session.title)
            }
        }
        return nil
    }

    func swapPlace() {
        guard let workout else { return }
        RightHereStore.set(isRightHere(workout.session) ? .gym : .here, on: DayKey.of(.now))
        read()
    }

    // MARK: Start, and coming back

    /// Opens what the page offers. False: there is nothing to open, Home is next.
    func act(_ action: FirstWorkoutPage.Action) -> Bool {
        switch action {
        case .home:
            return false
        case .easy:
            guard let easy else { return false }
            launch = LiveSessionLaunch(planned: easy, kind: .mobility)
        case .start:
            guard let workout else { return true }
            let kind: WorkoutKind = switch workout.mode {
            case .afterPractice: .afterPractice
            case .gymDay: .gym
            case .mobility: .mobility
            case .travel: .travel
            }
            launch = LiveSessionLaunch(planned: workout.session, kind: kind)
        }
        return true
    }

    /// A workout was opened, or an answer paused today: Home goes on from there (true). Closed at the two questions: this page
    /// again, with whatever was told meanwhile left out.
    func isOverAfterWorkout() -> Bool {
        if !athlete.sessions.isEmpty || TodayEngine.trainingHold() != nil { return true }
        read()
        return false
    }
}

/// The first exercises of a workout, each with its dose; a tap shows how it is done.
struct FirstExercises: View {
    let session: GeneratedSession
    let catalogue: Catalogue?
    @Binding var showsAll: Bool
    let onOpen: (CatalogueItem?) -> Void

    var body: some View {
        let middle = session.items.filter { ($0.block ?? .primaryStrength).part == .workout }
        let items = middle.isEmpty ? session.items : middle
        let shown = showsAll ? items : Array(items.prefix(3))
        VStack(spacing: 0) {
            ForEach(Array(shown.enumerated()), id: \.offset) { _, item in exercise(item) }
        }
        if items.count > shown.count {
            let hidden = items.count - shown.count
            QuietLink(tr("Show \(hidden) more")) { showsAll = true }
        }
    }

    private func exercise(_ planned: GeneratedPlannedItem) -> some View {
        let item = catalogue?.item(planned.itemSlug)
        return Button { onOpen(item) } label: {
            HStack(alignment: .firstTextBaseline, spacing: Space.s) {
                Text(verbatim: item?.name ?? planned.itemSlug)
                    .foregroundStyle(AppTheme.ink)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(verbatim: Self.dose(planned.dose))
                    .foregroundStyle(AppTheme.secondaryText)
                    .accessibilityLabel(DoseFormatter.text(planned.dose))
            }
            .font(.body)
            .fixedSize(horizontal: false, vertical: true)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.pressable)
        .disabled(item == nil)
        .accessibilityHint("How to do it")
    }

    /// "2 × 8", "2 × 30 s": short beside a name; VoiceOver reads the whole sentence.
    private static func dose(_ dose: Dose) -> String {
        let sets = dose.sets, seconds = dose.seconds ?? 0
        switch dose.kind {
        case "reps": return "\(sets) × \(dose.reps ?? 0)"
        case "time": return tr("\(sets) × \(seconds) s")
        default: return DoseFormatter.text(dose)
        }
    }
}

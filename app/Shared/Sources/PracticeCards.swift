import SwiftUI

/// What the athlete answered about practice on Home (`PracticeRoutine`).
@MainActor
enum PracticeAnswers {
    static let answeredKey = "schedule.practiceAsked"
    static let declinedKey = "schedule.routineDeclinedUntil"

    static func answered(_ day: String) -> Bool {
        (UserDefaults.standard.stringArray(forKey: answeredKey) ?? []).contains(day)
    }

    /// Went: a practice log (how it went stays "not said", 0); didn't go: no
    /// practice that day, so the calendar stops showing it from the schedule.
    static func save(_ answer: PracticeRoutine.Answer, on date: Date, sportSlug: String?, kind: String? = nil, calendar: Calendar = .current) {
        let day = DayKey.of(date, calendar: calendar)
        if let hard = answer.hard {
            if let sportSlug {
                // The kind it was on the schedule (on snow, dry land) goes on the log.
                var log = PracticeLog(day: day, sportSlug: sportSlug, types: [], hard: hard, went: 0, mood: 0,
                                      note: PracticeLog.confirmedNote)
                log.kind = kind
                PracticeLogStore.save(log)
            }
        } else {
            PracticeOverride.set(false, on: day)
        }
        let kept = ((UserDefaults.standard.stringArray(forKey: answeredKey) ?? []) + [day]).suffix(30)
        UserDefaults.standard.set(Array(kept), forKey: answeredKey)
        NotificationCenter.default.post(name: WeeklyPlan.inputsChanged, object: nil)
    }

    static var routineDeclinedUntil: Date? {
        UserDefaults.standard.object(forKey: declinedKey) as? Date
    }

    /// "No": the same offer stays away for six weeks (P16).
    static func declineRoutine(now: Date = .now) {
        UserDefaults.standard.set(now.addingTimeInterval(Double(PracticeRoutine.declineDays) * 86_400), forKey: declinedKey)
    }
}

/// "How was practice yesterday?": one tap, the next morning only (P17).
struct PracticeAskCard: View {
    /// The sport's word, or the day's kind ("dry land").
    var noun: String = "practice"
    let answer: (PracticeRoutine.Answer) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Text(verbatim: NowCard.sentence(tr("How was \(NowCard.inside(noun)) yesterday?")))
                .font(.body.weight(.medium))
                .foregroundStyle(AppTheme.ink)
                .fixedSize(horizontal: false, vertical: true)
            FitRow(spacing: Space.xs) {
                button("Normal", .normal)
                button("Hard", .hard)
                button("Didn't go", .didntGo)
            }
        }
        .homeMessage()
    }

    private func button(_ title: String, _ value: PracticeRoutine.Answer) -> some View {
        Button { answer(value) } label: { Text(title).frame(maxWidth: .infinity) }
            .buttonStyle(.secondary)
    }
}

/// "Practice every Tuesday and Thursday?": offered from the logs, never assumed (P14).
struct RoutineOfferCard: View {
    let weekdays: Set<Int>
    let decide: (Bool) -> Void
    let adjust: () -> Void

    /// "Tuesday, Thursday" in the athlete's language, Monday first.
    private var days: String {
        var named = Calendar.current
        named.locale = AppLanguage.locale
        let symbols = named.standaloneWeekdaySymbols
        return weekdays.sorted { ($0 + 5) % 7 < ($1 + 5) % 7 }.filter { symbols.indices.contains($0 - 1) }
            .map { symbols[$0 - 1] }.joined(separator: ", ")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Text(verbatim: tr("Practice every week: \(days)?"))
                .font(.body.weight(.medium))
                .foregroundStyle(AppTheme.ink)
                .fixedSize(horizontal: false, vertical: true)
            FitRow(spacing: Space.xs) {
                Button { decide(true) } label: { Text("Add").frame(maxWidth: .infinity) }
                Button { adjust() } label: { Text("Change days").frame(maxWidth: .infinity) }
                Button { decide(false) } label: { Text("No").frame(maxWidth: .infinity) }
            }
            .buttonStyle(.secondary)
        }
        .homeMessage()
    }
}

/// "How long have you done strength training?" for an athlete the setup never asked. It belongs under a finished workout,
/// never on Home (canon conflict 14); Me → Gym experience asks the same at any time.
struct ExperienceAskCard: View {
    let answer: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Text("How long have you done strength training?")
                .font(.body.weight(.medium))
                .foregroundStyle(AppTheme.ink)
                .fixedSize(horizontal: false, vertical: true)
            Text("Then your workouts fit you.")
                .font(.footnote)
                .foregroundStyle(AppTheme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
            Button("Answer", action: answer)
                .buttonStyle(.secondary)
        }
        .homeMessage()
    }
}

/// Check-in reminders are off by default: offered once on Home. "No thanks" is final here; Me keeps the switch.
struct ReminderOfferCard: View {
    static let answeredKey = "reminder.offerAnswered"
    let time: String
    let onYes: () -> Void
    let onChangeTime: () -> Void
    let onNo: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Text(verbatim: tr("Want a check-in reminder at \(time)?"))
                .font(.body.weight(.medium))
                .foregroundStyle(AppTheme.ink)
                .fixedSize(horizontal: false, vertical: true)
            FitRow(spacing: Space.xs) {
                Button(action: onYes) { Text("Yes").frame(maxWidth: .infinity) }
                Button(action: onChangeTime) { Text("Change the time").frame(maxWidth: .infinity) }
            }
            .buttonStyle(.secondary)
            QuietLink("No thanks", action: onNo)
        }
        .homeMessage()
    }
}

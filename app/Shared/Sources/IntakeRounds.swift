import Foundation

/// The questions about the athlete in rounds (F109, K8): three that are used at once, the rest one at a time later. An
/// answer counts from the moment it is given, not after the last question. Foundation only (harness).
public enum IntakeRounds {
    /// What ATHLE reads at once: pressure and confidence for the long read on big moments, mistake for the one on resetting.
    public static let first = ["pressure", "mistake", "confidence"]
    /// Nights after which the usual sleep is known: from then on nobody is asked how long they sleep.
    public static let nightsKnown = 14

    /// Every answer: what is saved, with the open draft on top.
    public static func answers(_ state: AcademyState) -> [String: String] {
        state.intake.merging(state.intakeDraft?.answers ?? [:]) { _, draft in draft }
            .filter { !$0.value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }

    /// The questions still worth asking, the first three first. An answer already given stays editable (`all` keeps it).
    public static func all(_ questions: [IntakeQuestion], answers: [String: String], nights: Int) -> [IntakeQuestion] {
        let asked = questions.filter { $0.id != "sleep" || nights < nightsKnown || answers[$0.id] != nil }
        return first.compactMap { id in asked.first { $0.id == id } } + asked.filter { !first.contains($0.id) }
    }

    /// What one visit asks:
    /// - a tapped answer: that question alone (B142);
    /// - else the first three, while one of them is open;
    /// - else the others that are open, else (all answered) everything, to change.
    public static func round(_ questions: [IntakeQuestion], answers: [String: String], nights: Int, only id: String?) -> [IntakeQuestion] {
        if let id, let one = questions.first(where: { $0.id == id }) { return [one] }
        let all = all(questions, answers: answers, nights: nights)
        let start = all.filter { first.contains($0.id) }
        if start.contains(where: { answers[$0.id] == nil }) { return start }
        let open = all.filter { answers[$0.id] == nil }
        return open.isEmpty ? all : open
    }

    /// Questions of the current round still open ("3 questions about you").
    public static func open(_ questions: [IntakeQuestion], answers: [String: String], nights: Int) -> [IntakeQuestion] {
        round(questions, answers: answers, nights: nights, only: nil).filter { answers[$0.id] == nil }
    }
}

import Foundation

/// Questions closed before their last page (the phone rings, a swipe too far): opened again soon, they go on at the same
/// page with what was answered. Kept in memory only: nothing half answered is stored, backed up or read by the plan.
/// Foundation only (harness: `UnfinishedAnswersTests`).
struct UnfinishedAnswers<Page: Equatable, Answers: Equatable, Basis: Equatable> {
    let athleteID: String
    /// `DayKey` of the day the answers are about.
    let day: String
    let page: Page
    let answers: Answers
    /// What the questions were asked on (pain, practice, sleep already said…).
    let basis: Basis
    let at: Date

    /// The page and answers to go on with. Nil starts over: another athlete or day, too long ago to still be how they
    /// feel, or something was said elsewhere since.
    func resume(athleteID: String, day: String, basis: Basis, within limit: TimeInterval, now: Date = .now) -> (page: Page, answers: Answers)? {
        let age = now.timeIntervalSince(at)
        guard athleteID == self.athleteID, day == self.day, basis == self.basis, age >= 0, age <= limit else { return nil }
        return (page, answers)
    }
}

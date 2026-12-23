import Foundation

/// The setup's answers so far, kept on this phone until the setup is saved (B006, B042): closing the app, or iOS
/// ending it, during the questions or the tour opens the same page again with every answer. Each field is optional and
/// the page is a plain name, so pages can come and go between versions; an unknown page starts at the first one.
public struct SetupDraft: Codable, Equatable, Sendable {
    /// Whose setup it is: another athlete on this phone never gets these answers.
    public var athleteID: String
    /// The page to open ("season"). While the plan is being built, save the page after it: the build has nothing to repeat.
    public var page: String
    public var sportSlug: String?
    public var positionSlug: String?
    public var formatSlug: String?
    public var seasonStart: Date?
    public var seasonEnd: Date?
    public var equipment: [String]?
    public var trainsUnderCoach: Bool?
    /// `TrainingExperience`'s raw value, or "unsure".
    public var experience: String?
    public var tracksWithDevice: Bool?
    /// `TrackingDevice` raw values.
    public var devices: [String]?
    public var goal: String?
    public var motivation: String?
    /// Minutes after midnight.
    public var reminderMinutes: Int?
    /// 1 = Sunday … 7 = Saturday; nil = not asked or "not sure".
    public var practiceWeekdays: [Int]?

    public init(athleteID: String, page: String) {
        self.athleteID = athleteID
        self.page = page
    }
}

public enum SetupDraftStore {
    /// This phone's own: not in any backup group, and `LocalWipe` removes it with everything else.
    static let key = "onboarding.setupDraft"

    /// Call on every page change and every answer.
    public static func save(_ draft: SetupDraft, _ defaults: UserDefaults = .standard) {
        defaults.set(try? JSONEncoder().encode(draft), forKey: key)
    }

    public static func load(athleteID: String, _ defaults: UserDefaults = .standard) -> SetupDraft? {
        guard let data = defaults.data(forKey: key), let draft = try? JSONDecoder().decode(SetupDraft.self, from: data),
              draft.athleteID == athleteID else { return nil }
        return draft
    }

    /// Once the setup is saved for real.
    public static func clear(_ defaults: UserDefaults = .standard) { defaults.removeObject(forKey: key) }
}

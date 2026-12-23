import Foundation

/// What a workout from Health or told in Tell ATHLE keeps as its note: "Run · from your Apple Watch". Kept in English, so
/// the activity can be read back in every language (the leg load, the body map and the check go by it); each part is
/// translated when it is shown. Notes older builds saved already translated are read too. Foundation only (harness).
public enum WorkoutNote {
    static let from = " · from your ", told = " · told ATHLE"

    public static func imported(_ activity: String, device: String) -> String { activity + from + device }
    public static func told(_ title: String) -> String { title + told }

    /// "Run", also from a note saved as "Lauf · aus deinem Apple Watch". A told title comes back as it is.
    public static func activity(_ note: String?) -> String {
        let first = (note ?? "Workout").components(separatedBy: " · ").first ?? "Workout"
        return activities.contains(first) ? first : byShownName.value[first] ?? first
    }

    /// "Apple Watch"; "watch" when the note doesn't say.
    public static func device(_ note: String?) -> String {
        (note ?? "").components(separatedBy: from).dropFirst().first ?? "watch"
    }

    /// Every activity name `HealthKitManager.activityName` and the check write.
    static let activities: Set<String> = [
        "Archery", "Australian football", "Badminton", "Baseball", "Basketball", "Bowling", "Boxing", "Cardio", "Climb", "Core", "Cricket",
        "Cross-country ski", "Cross training", "Curling", "Dance", "Disc sports", "Downhill ski", "Elliptical", "Equestrian", "Fencing",
        "Football", "Golf", "Gymnastics", "Handball", "HIIT", "Hike", "Hockey", "Jump rope", "Lacrosse", "Martial arts", "Mobility", "Paddle",
        "Pickleball", "Pilates", "Racquetball", "Ride", "Row", "Rugby", "Run", "Sailing", "Skate", "Snowboard", "Snow sports", "Soccer",
        "Softball", "Squash", "Stairs", "Step", "Strength training", "Surf", "Swim", "Table tennis", "Tennis", "Track", "Triathlon",
        "Volleyball", "Walk", "Water fitness", "Water polo", "Water sports", "Workout", "Wrestling", "Yoga"
    ]

    /// The name in the athlete's language → the English one.
    private static let byShownName = PerLanguage {
        Dictionary(activities.sorted().map { (AppLanguage.t($0), $0) }, uniquingKeysWith: { first, _ in first })
    }
}

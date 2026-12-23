import Foundation

/// The four areas' names, in one place (#40, canon decision 10). "Twin" becomes "Body" only when the name test with
/// athletes says so: then `body` changes here, once, and every page, tab, hint and sheet follows. Code, links and
/// stored data keep saying twin / academy whatever this says.
public enum AreaNames {
    public static let home = "Home"
    /// NAME TEST: "Body" after a passed test. The one line to change.
    public static let body = "Twin"
    public static let campus = "Campus"
    public static let workout = "Workout"

    /// The line under a page's name, for the two names that say little on their own.
    public static let bodyLine = "How you're doing today"
    public static let campusLine = "Short lessons"
}

/// "Back" means three things, and one key for all of them put "go back" into the pain list in German and Italian and
/// "spine" on the back button in the other four languages (N042, N052). Three texts now, so three keys.
public enum BackWord {
    /// The place that hurts (also `PainArea.back.title`).
    public static let place = "Back"
    /// The button that leaves a page.
    public static let button = "Go back"
    /// The figure seen from behind.
    public static let figure = "From behind"
}

import SwiftUI

// MARK: - The part of the day

/// Home changes its purpose through the day — PREPARE, PERFORM, REFLECT —
/// and its light with it. Same app, same dark design; only the ambient glow,
/// the greeting, the hero and the call to action change.
public enum DayPhase: String, Sendable, CaseIterable {
    /// 5:00–11:30: prepare. What does my body feel like, what's planned?
    case morning
    /// 11:30–17:30: perform. What's next? Start it.
    case day
    /// 17:30–24:00: reflect. What happened, what did I learn?
    case evening
    /// 0:00–5:00: rest. Nothing to do but sleep.
    case night

    public static func at(_ date: Date, calendar: Calendar = .current) -> DayPhase {
        at(minute: minuteOfDay(date, calendar: calendar))
    }

    public static func at(minute: Int) -> DayPhase {
        switch minute {
        case 300..<690: .morning
        case 690..<1050: .day
        case 1050..<1440: .evening
        default: .night
        }
    }

    static func minuteOfDay(_ date: Date, calendar: Calendar = .current) -> Int {
        calendar.component(.hour, from: date) * 60 + calendar.component(.minute, from: date)
    }

    public var greeting: String {
        switch self {
        case .morning: "Good morning"
        case .day: "Good afternoon"
        case .evening: "Good evening"
        case .night: "Good night"
        }
    }

    public var systemImage: String {
        switch self {
        case .morning: "sunrise.fill"
        case .day: "sun.max.fill"
        case .evening: "sunset.fill"
        case .night: "moon.stars.fill"
        }
    }

    /// The training ember (V8), with the character of the hour: lighter in
    /// the morning, pure in the day, deeper in the evening.
    public var red: Color {
        switch self {
        case .morning: Color(rgb: 0xFDBA8C)
        case .day: AppTheme.red
        case .evening: Color(rgb: 0xF97316)
        case .night: Color(rgb: 0xD9480F)
        }
    }
}

// MARK: - Ambient light

/// The glow at the top of Home: a colour and a strength that drift through
/// the day. Anchors hold for hours and blend into each other over an hour or
/// two, so 5:29 pm and 5:31 pm look the same.
public struct AmbientLight: Equatable, Sendable {
    public var red: Double
    public var green: Double
    public var blue: Double
    public var strength: Double

    /// (minute of the day, light). Wraps around midnight.
    static let anchors: [(minute: Int, light: AmbientLight)] = [
        (0, .night), (270, .night),          // until 4:30 near-black with faint deep violet
        (390, .morning), (630, .morning),    // 6:30–10:30 soft lavender morning light
        (750, .day), (990, .day),            // 12:30–16:30 pure ATHLE violet
        (1110, .evening), (1350, .evening),  // 18:30–22:30 deep violet
        (1440, .night),
    ]

    static let night = AmbientLight(red: 0.16, green: 0.07, blue: 0.36, strength: 0.22)
    static let morning = AmbientLight(red: 0.66, green: 0.42, blue: 0.98, strength: 0.30)
    static let day = AmbientLight(red: 0.55, green: 0.36, blue: 0.96, strength: 0.22)
    static let evening = AmbientLight(red: 0.33, green: 0.13, blue: 0.62, strength: 0.38)

    public static func at(_ date: Date, calendar: Calendar = .current) -> AmbientLight {
        at(minute: DayPhase.minuteOfDay(date, calendar: calendar))
    }

    public static func at(minute: Int) -> AmbientLight {
        let m = ((minute % 1440) + 1440) % 1440
        for index in 0..<(anchors.count - 1) {
            let (from, to) = (anchors[index], anchors[index + 1])
            guard m >= from.minute, m <= to.minute else { continue }
            let span = Double(to.minute - from.minute)
            let t = span == 0 ? 0 : Double(m - from.minute) / span
            return from.light.mixed(with: to.light, t: t)
        }
        return .night
    }

    func mixed(with other: AmbientLight, t: Double) -> AmbientLight {
        let t = min(max(t, 0), 1)
        func lerp(_ a: Double, _ b: Double) -> Double { a + (b - a) * t }
        return AmbientLight(red: lerp(red, other.red), green: lerp(green, other.green),
                            blue: lerp(blue, other.blue), strength: lerp(strength, other.strength))
    }

    public var color: Color { Color(red: red, green: green, blue: blue) }
}

/// A hero button's label: "CHECK IN →".
struct HeroCTALabel: View {
    let title: String
    init(_ title: String) { self.title = title }

    var body: some View {
        HStack(spacing: Space.xs) {
            Text(title)
            Image(systemName: "arrow.right").font(.subheadline.weight(.medium))
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
    }
}

/// Readiness as an instrument: a thin three-part line, the current state lit.
/// Never a number.
struct ReadinessScale: View {
    let level: TodayReadiness

    private static let order: [TodayReadiness] = [.recovery, .reduced, .normal]

    var body: some View {
        HStack(spacing: Space.xxs) {
            ForEach(Self.order, id: \.rawValue) { step in
                let lit = step == level
                Capsule()
                    .fill(lit ? AppTheme.color(for: step.band) : AppTheme.ink.opacity(0.10))
                    .frame(height: lit ? 4 : 2)
            }
        }
        .frame(height: 8)
        .accessibilityHidden(true)
    }
}

// MARK: - The week

/// "Your week" on Home: one small block, not accounting software.
public struct WeekSummary: Equatable, Sendable {
    public let practices: Int
    public let workouts: Int
    public let mobility: Int
    public let checkIns: Int
    /// Days of the week so far (Monday = 1 … today).
    public let daysSoFar: Int
    /// Monday … Sunday: something done that day (a check-in, practice or workout).
    public let active: [Bool]

    /// `sessions`: when each workout started and whether it was mobility.
    public static func make(now: Date, sessions: [(date: Date, mobility: Bool)], practiceDays: [String],
                            checkInDates: [Date], calendar: Calendar = .current) -> WeekSummary {
        var monday = calendar
        monday.firstWeekday = 2
        let start = monday.dateInterval(of: .weekOfYear, for: now)?.start ?? calendar.startOfDay(for: now)
        let days = (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: start) }
        let keys = days.map { DayKey.of($0, calendar: calendar) }
        let inWeek = { (date: Date) in date >= start && date < (calendar.date(byAdding: .day, value: 7, to: start) ?? now) }
        let weekSessions = sessions.filter { inWeek($0.date) }
        let weekPractices = Set(practiceDays.filter { keys.contains($0) })
        let checkInDays = Set(checkInDates.filter(inWeek).map { DayKey.of($0, calendar: calendar) })
        let sessionDays = Set(weekSessions.map { DayKey.of($0.date, calendar: calendar) })
        let today = calendar.startOfDay(for: now)
        return WeekSummary(
            practices: weekPractices.count,
            workouts: weekSessions.filter { !$0.mobility }.count,
            mobility: weekSessions.filter(\.mobility).count,
            checkIns: checkInDays.count,
            daysSoFar: days.filter { $0 <= today }.count,
            active: keys.map { checkInDays.contains($0) || sessionDays.contains($0) || weekPractices.contains($0) }
        )
    }
}

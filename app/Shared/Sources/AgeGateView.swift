import Foundation
import SwiftUI

/// §2: "Age gate at first launch, before anything else." The pure decision
/// logic is separated from the view so it is testable without a simulator —
/// a plain year subtraction is wrong right at the boundary (someone born on
/// today's date 13 years ago IS 13, not 12), so this walks whole calendar
/// years the same way `Calendar` does rather than comparing years alone.
public enum AgeGateResult: Equatable, Sendable {
    case underMinimum
    case eligible
}

public enum AgeGate {
    public static let minimumAge = 13

    public static func evaluate(birthDate: Date, now: Date = .now, calendar: Calendar = .current) -> AgeGateResult {
        let age = calendar.dateComponents([.year], from: birthDate, to: now).year ?? 0
        return age >= minimumAge ? .eligible : .underMinimum
    }
}

/// Page 2 of the setup (#40, change 2): the birthday, typed as three numbers in the order this phone's region writes a date.
/// Typed, not tapped away: "a yes/no gate is trivially lied past and Apple knows it." Under 13 stops here entirely (§2/§23:
/// under-13 support is a materially different app), a hard stop, not a warning.
///
/// The terms stand here and not on the welcome page, and only from 13 on: nobody agrees to anything before the age is
/// known, and under 16 in the EU, EEA and Switzerland a parent decides, so there the two links stand without "you agree".
public struct AgeGateView: View {
    @State private var entry: BirthdayEntry
    /// The wheel, for VoiceOver and Switch Control; it opens on today, so nothing counts until it was turned.
    @State private var wheel: Date
    @State private var turned: Bool
    @FocusState private var focus: BirthdayEntry.Field?
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    #if os(iOS)
    @Environment(\.accessibilitySwitchControlEnabled) private var switchControl
    #else
    private let switchControl = false
    #endif
    private let onEligible: (Date) -> Void
    private let onBack: (() -> Void)?

    /// `initial`: the date the athlete already gave, when they come back to this page.
    public init(initial: Date? = nil, onBack: (() -> Void)? = nil, onEligible: @escaping (Date) -> Void) {
        self.onEligible = onEligible
        self.onBack = onBack
        _entry = State(initialValue: initial.map { BirthdayEntry(date: $0) } ?? BirthdayEntry())
        _wheel = State(initialValue: initial ?? .now)
        _turned = State(initialValue: initial != nil)
    }

    private var usesWheel: Bool { voiceOver || switchControl }

    private var check: BirthdayEntry.Check {
        usesWheel ? (turned ? .date(Calendar.current.startOfDay(for: wheel)) : .incomplete) : entry.check()
    }

    private var birthDate: Date? {
        if case .date(let date) = check { return date }
        return nil
    }

    private var eligible: Bool { birthDate.map { AgeGate.evaluate(birthDate: $0) == .eligible } ?? false }

    /// Nothing may leave this phone until a parent agrees (`ParentConsent`).
    private var needsParent: Bool {
        birthDate.map { ParentConsent.needsConsent(birthDate: $0, regionCode: Locale.current.region?.identifier) } ?? false
    }

    public var body: some View {
        SetupScaffold(question: 1, title: "When's your birthday?", line: "We use it to set safe training for your age.",
                      enabled: eligible, onBack: onBack, onContinue: { if let birthDate, eligible { onEligible(birthDate) } }) {
            VStack(alignment: .leading, spacing: Space.m) {
                if usesWheel { wheelPicker } else { fields }
                answer
            }
            VStack(alignment: .leading, spacing: Space.s) {
                Text("General training information, not medical advice. Talk to your coach or athletic trainer before changing how you train. Stop and tell an adult if something hurts.")
                    .font(.caption)
                    .foregroundStyle(AppTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
                if eligible { TermsLine(agrees: !needsParent) }
            }
        }
        .onAppear { if birthDate == nil, !usesWheel { focus = BirthdayEntry.order().first } }
    }

    // MARK: Three numbers

    private var fields: some View {
        FitRow(spacing: Space.s) {
            ForEach(BirthdayEntry.order(), id: \.self) { field in
                TextField(placeholder(field), text: binding(field))
                    .font(.title3.monospacedDigit())
                    .multilineTextAlignment(.center)
                    #if os(iOS)
                    .keyboardType(.numberPad)
                    #endif
                    .focused($focus, equals: field)
                    .frame(minWidth: 72)
                    .fieldSurface()
                    .accessibilityLabel(AppLanguage.t(placeholder(field)))
            }
        }
    }

    private func placeholder(_ field: BirthdayEntry.Field) -> String {
        switch field {
        case .day: "Day"
        case .month: "Month"
        case .year: "Year"
        }
    }

    private func binding(_ field: BirthdayEntry.Field) -> Binding<String> {
        Binding(get: { entry[field] }, set: { new in
            let before = entry[field]
            entry[field] = new
            // Moves on by itself once nothing more fits, never while something is being deleted.
            guard entry[field].count > before.count, entry.isFull(field) else { return }
            let order = BirthdayEntry.order()
            let next: BirthdayEntry.Field? = order.firstIndex(of: field).flatMap { index in
                order.dropFirst(index + 1).first { later in entry[later].isEmpty }
            }
            focus = next
        })
    }

    private var wheelPicker: some View {
        DatePicker("Date of birth", selection: $wheel, in: ...Date.now, displayedComponents: .date)
            .datePickerStyle(.wheel)
            .labelsHidden()
            .frame(maxWidth: .infinity)
            .accessibilityLabel("Date of birth")
            .onChange(of: wheel) { _, _ in turned = true }
            .cardStyle(padding: Space.xs)
    }

    // MARK: What the date means

    /// The date in words with the age: the check against a mistyped year.
    @ViewBuilder
    private var answer: some View {
        switch check {
        case .incomplete:
            EmptyView()
        case .impossible:
            line("That date doesn't exist. Check the day and month.")
        case .date(let date):
            if eligible {
                VStack(alignment: .leading, spacing: Space.xs) {
                    let written = Self.long(date), age = PlanGenerator.ageInYears(birthDate: date, now: .now)
                    line(tr("\(written) · \(age) years old"))
                    if needsParent { line("You can start now. Your training stays on this phone unless a parent says yes.") }
                }
            } else {
                line("ATHLE is for athletes 13 and up. Come back once you turn 13.")
                    .accessibilityLabel("You must be 13 or older to use ATHLE")
            }
        }
    }

    private func line(_ text: String) -> some View {
        Text(text)
            .font(.body)
            .foregroundStyle(AppTheme.ink)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private static func long(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.calendar = BirthdayEntry.gregorian()
        formatter.locale = AppLanguage.locale
        formatter.dateStyle = .long
        formatter.timeStyle = .none
        return formatter.string(from: date)
    }
}

/// The terms and the privacy policy in one line, both links inside it. `agrees: false` (a parent decides): only the links.
struct TermsLine: View {
    var agrees = true

    var body: some View {
        let terms = AppConfig.backendBaseURL.appending(path: "terms").absoluteString
        let privacy = AppConfig.backendBaseURL.appending(path: "privacy").absoluteString
        let line = agrees
            ? tr("By continuing you agree to the [Terms of Use](\(terms)) and the [Privacy Policy](\(privacy)).")
            : tr("[Terms of Use](\(terms)) · [Privacy Policy](\(privacy))")
        Text((try? AttributedString(markdown: line)) ?? AttributedString(line))
            .font(.caption)
            .foregroundStyle(AppTheme.secondaryText)
            .tint(AppTheme.ink)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// The frame of every setup page: a bar that counts the five questions, one title, at most one line under it, and one
/// button at the foot that says what is missing. Words are never cut: the page scrolls.
struct SetupScaffold<Content: View>: View {
    let question: Int?
    let title: String
    let line: String?
    let button: String
    let enabled: Bool
    let missing: String?
    /// The keyboard is up, or nothing can be said yet: the button would only cover what the athlete is reading.
    let hidesButton: Bool
    let onBack: (() -> Void)?
    let onContinue: () -> Void
    let content: Content

    init(question: Int?, title: String, line: String? = nil, button: String = "Continue", enabled: Bool = true, missing: String? = nil,
         hidesButton: Bool = false, onBack: (() -> Void)?, onContinue: @escaping () -> Void, @ViewBuilder content: () -> Content) {
        self.question = question
        self.title = title
        self.line = line
        self.button = button
        self.enabled = enabled
        self.missing = missing
        self.hidesButton = hidesButton
        self.onBack = onBack
        self.onContinue = onContinue
        self.content = content()
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: Space.m) {
                if let onBack {
                    CircleIconButton(systemImage: "chevron.left", accessibilityLabel: BackWord.button, action: onBack)
                }
                if let question {
                    StepProgressBar(progress: Double(question) / Double(SetupPage.questions))
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(tr("Question \(question) of \(SetupPage.questions)"))
                } else {
                    Spacer(minLength: 0)
                }
            }
            .frame(height: Layout.barButton)
            .padding(.horizontal, Layout.page)
            .padding(.top, Layout.barTop)
            ScrollView {
                VStack(alignment: .leading, spacing: Space.xl) {
                    QuestionTitle(title, hint: line)
                    content
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, Layout.page)
                .padding(.top, Layout.titleTop)
                .padding(.bottom, Space.xl)
                .id("setup.top")
            }
            .scrollBounceBehavior(.basedOnSize)
            if !hidesButton { QuestionFlowButton(title: button, enabled: enabled, missing: missing, action: onContinue) }
        }
        .appScreen()
    }
}

#Preview {
    AgeGateView(onEligible: { _ in })
}

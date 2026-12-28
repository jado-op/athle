import SwiftUI

// The Campus tab and the pages behind "More" (#40, canon 3.5): Step by step · Long reads · Mind exercises · About you.
// The first page is `CampusView`: one lesson, four tiles, More. No question about the athlete stands before the first lesson.

struct CampusPage: View {
    let athlete: Athlete

    var body: some View { CampusView(athlete: athlete) }
}

/// The page every part behind "More" sits on: a title, one line, its rows.
private struct CampusSubpage<Content: View>: View {
    let title: String
    var line: String? = nil
    @ViewBuilder let content: () -> Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.xl) {
                ScreenTitle(title, subtitle: line)
                content()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Layout.page)
            .padding(.top, Space.xs)
            .padding(.bottom, Space.xl)
        }
        .scrollIndicators(.hidden)
        .appScreen()
    }
}

private struct CampusLine: View {
    var body: some View { Rectangle().fill(AppTheme.hairline).frame(height: 1) }
}

// MARK: - More

struct CampusMoreView: View {
    let athlete: Athlete
    let onExercises: () -> Void
    /// Bumped when an answer changes: AcademyStore isn't observed.
    @State private var revision = 0

    var body: some View {
        CampusSubpage(title: "More") {
            let _ = revision
            let intake = CampusIntake(athlete)
            RowGroup {
                let steps = CampusPathways.shown().count
                if steps > 0 {
                    NavigationLink(value: CampusView.Destination.steps) {
                        CampusLinkRow(title: "Step by step", detail: "Lessons that belong together, in order", value: "\(steps)")
                    }
                    .buttonStyle(.pressable)
                    CampusLine()
                }
                NavigationLink(value: CampusView.Destination.longReads) {
                    CampusLinkRow(title: "Long reads", detail: "What to do this week, and the whole story", value: "\(AcademyContent.briefings.count)")
                }
                .buttonStyle(.pressable)
                CampusLine()
                Button(action: onExercises) {
                    CampusLinkRow(title: "Mind exercises", detail: "Short things to try in practice")
                }
                .buttonStyle(.pressable)
                CampusLine()
                NavigationLink(value: CampusView.Destination.aboutYou) {
                    CampusLinkRow(title: "About you", detail: tr("\(intake.answered) of \(intake.questions.count) answered"))
                }
                .buttonStyle(.pressable)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: CampusAboutYouView.changed)) { _ in revision += 1 }
    }
}

/// Step by step: a few routes through connected lessons, to browse — never a course (Phase 3.1B G).
struct CampusStepsView: View {
    var body: some View {
        CampusSubpage(title: "Step by step") {
            RowGroup {
                ForEach(Array(CampusPathways.shown().enumerated()), id: \.element.id) { index, pathway in
                    if index > 0 { CampusLine() }
                    NavigationLink(value: pathway) {
                        CampusLinkRow(title: pathway.title, value: tr("\(pathway.lessons.count) lessons"))
                    }
                    .buttonStyle(.pressable)
                }
            }
        }
    }
}

// MARK: - Long reads

/// The long reads: the ones that fit the athlete's own data first, read ones last (F227).
struct CampusLongReadsView: View {
    let athlete: Athlete

    @State private var state = AcademyState()
    @State private var report: TwinReport?
    @State private var reading: AcademyHomeView.ReadingTarget?

    private var familyID: String { AcademyContent.familyID(forSport: athlete.activeSport?.sportSlug) }

    var body: some View {
        CampusSubpage(title: "Long reads", line: "Each one starts with what to do this week.") {
            let assigned = Set(report?.assigned.map(\.id) ?? [])
            let briefings = LongReads.ordered(AcademyContent.briefings, read: Set(state.read.keys), assigned: assigned)
            RowGroup {
                ForEach(Array(briefings.enumerated()), id: \.element.id) { index, briefing in
                    if index > 0 { CampusLine() }
                    Button {
                        reading = AcademyHomeView.ReadingTarget(briefing: briefing, insight: report?.insights.first { $0.kind == briefing.insight })
                    } label: {
                        row(briefing, picked: assigned.contains(briefing.id), read: state.read[briefing.id] != nil)
                    }
                    .buttonStyle(.pressable)
                }
            }
        }
        .onAppear(perform: load)
        .closesForRoutes { reading = nil }
        .fullScreenCover(item: $reading, onDismiss: load) { target in
            BriefingReaderView(briefing: target.briefing, insight: target.insight, alreadyRead: state.read[target.briefing.id] != nil,
                               familyID: familyID)
        }
    }

    private func row(_ briefing: Briefing, picked: Bool, read: Bool) -> some View {
        let words = LongReads.words(for: briefing, family: AcademyContent.pack.families[familyID] ?? .general)
        return HStack(spacing: Space.s) {
            VStack(alignment: .leading, spacing: Space.xxs) {
                Text(verbatim: words.title)
                    .font(.body)
                    .foregroundStyle(AppTheme.ink)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Text(picked && !read ? tr("\(briefing.minutes) min · picked for you") : tr("\(briefing.minutes) min"))
                    .font(.footnote.monospacedDigit())
                    .foregroundStyle(AppTheme.secondaryText)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Image(systemName: read ? "checkmark" : "chevron.right")
                .font(.footnote.weight(.medium))
                .foregroundStyle(read ? AppTheme.green : AppTheme.mutedText)
                .accessibilityLabel(read ? "Read" : "")
                .accessibilityHidden(!read)
        }
        .padding(.vertical, Space.xs)
        .frame(minHeight: 56)
        .contentShape(Rectangle())
    }

    private func load() {
        state = AcademyStore.load()
        report = TwinAnalysis.report(TwinInputBuilder.input(athlete: athlete, state: state))
    }
}

// MARK: - About you

/// The questions still worth asking and what was answered, read once per draw.
@MainActor
struct CampusIntake {
    let questions: [IntakeQuestion]
    let answers: [String: String]

    init(_ athlete: Athlete) {
        let state = AcademyStore.load()
        answers = IntakeRounds.answers(state)
        questions = IntakeRounds.all(AcademyContent.intake(forSport: athlete.activeSport?.sportSlug), answers: answers,
                                     nights: TwinKnowledgeStore.nightsKnown(athlete, state: state))
    }

    var answered: Int { AcademyStore.answeredCount(answers, of: questions.map(\.id)) }
}

/// The questions about the athlete as rows; a tap asks or changes exactly that one (B142, F219). Nothing here is asked
/// anywhere else in Campus.
struct CampusAboutYouView: View {
    /// The tapped question. One value for the cover: with two, the first tap opened the old one.
    private struct Asked: Identifiable { let id: String }

    let athlete: Athlete
    @State private var intake: CampusIntake?
    @State private var asked: Asked?

    /// Posted when an answer may have changed (More counts the answers).
    static let changed = Notification.Name("ATHLE.campusAnswersChanged")

    private var sportSlug: String? { athlete.activeSport?.sportSlug }

    var body: some View {
        CampusSubpage(title: "About you", line: "No right or wrong. Only you see this.") {
            if let intake { rows(intake) }
        }
        .onAppear { intake = CampusIntake(athlete) }
        .closesForRoutes { asked = nil }
        .fullScreenCover(item: $asked, onDismiss: {
            intake = CampusIntake(athlete)
            NotificationCenter.default.post(name: Self.changed, object: nil)
        }) { question in
            IntakeInterviewView(sportSummary: AthleteStats.sportName(athlete), sportSlug: sportSlug, startAt: question.id,
                                nights: TwinKnowledgeStore.nightsKnown(athlete))
        }
    }

    private func rows(_ intake: CampusIntake) -> some View {
        let family = AcademyContent.family(forSport: sportSlug)
        return RowGroup {
            ForEach(Array(intake.questions.enumerated()), id: \.element.id) { index, question in
                if index > 0 { CampusLine() }
                VStack(alignment: .leading, spacing: 0) {
                    PlainRow(title: family.fill(AppLanguage.t(question.label)), value: summary(question, intake, family) ?? AppLanguage.t("Add")) {
                        asked = Asked(id: question.id)
                    }
                    .accessibilityHint("Change this answer")
                    if question.id == "injuries" {
                        Text("This is a note for you. If something hurts now, tell us in the check-in.")
                            .font(.footnote)
                            .foregroundStyle(AppTheme.secondaryText)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.bottom, Space.s)
                    }
                }
            }
        }
    }

    private func summary(_ question: IntakeQuestion, _ intake: CampusIntake, _ family: SportFamily) -> String? {
        guard let answer = intake.answers[question.id] else { return nil }
        if question.freeText { return answer }
        return question.options.first { $0.id == answer }.map { family.fill($0.summary) }
    }
}

import SwiftUI
#if canImport(WidgetKit)
import WidgetKit
#endif

// MARK: - Emergency card

/// Allergies, medical notes and who to call — filled in together with a
/// parent. Kept on this phone only (never uploaded or backed up): the app,
/// the Watch and an optional Lock Screen widget show it to someone helping.
public struct EmergencyCard: Codable, Sendable, Equatable {
    public struct Contact: Codable, Sendable, Equatable, Identifiable, Hashable {
        public var id = UUID()
        public var name: String
        public var relation: String
        public var phone: String

        public init(name: String = "", relation: String = "", phone: String = "") {
            self.name = name
            self.relation = relation
            self.phone = phone
        }
    }

    public var name = ""
    public var allergies = ""
    public var medicalNotes = ""
    public var medications = ""
    public var contacts: [Contact] = []

    public init() {}

    public var isEmpty: Bool {
        name.isEmpty && allergies.isEmpty && medicalNotes.isEmpty && medications.isEmpty && contacts.allSatisfy { $0.phone.isEmpty }
    }

    /// File in the shared container so the widget can read it.
    static var fileURL: URL? { AppIdentifiers.sharedContainer?.appending(path: "emergency-card.json") }

    public static func load() -> EmergencyCard {
        guard let url = fileURL, let data = try? Data(contentsOf: url) else { return EmergencyCard() }
        return (try? JSONDecoder().decode(EmergencyCard.self, from: data)) ?? EmergencyCard()
    }

    public func save() {
        guard let url = Self.fileURL else { return }
        if isEmpty {
            try? FileManager.default.removeItem(at: url)
        } else if let data = try? JSONEncoder().encode(self) {
            try? data.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        }
    }
}

/// Me → Emergency card. An empty card opens as the form, contact first; a finished card shows a call button for every
/// number (F250). Nothing typed is lost: X with changes asks, and a swipe down saves (B184).
struct EmergencyCardView: View {
    @Environment(\.dismiss) private var dismiss
    /// The athlete's own name for an empty card (Me passes it; nil = leave empty).
    var prefillName: String? = nil
    @State private var card = EmergencyCard.load()
    @State private var saved = EmergencyCard.load()
    @State private var editing = EmergencyCard.load().isEmpty
    @State private var asksToSave = false
    /// "Don't save" was chosen: the clean-up on disappear must not save what was typed.
    @State private var discarded = false
    @State private var showsWidgetHelp = false

    /// The card as it would be kept: empty contacts removed.
    private var cleaned: EmergencyCard {
        var copy = card
        copy.contacts.removeAll { $0.name.isEmpty && $0.phone.isEmpty }
        return copy
    }

    private var hasChanges: Bool { cleaned != saved }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.m) {
                    ScreenTitle("Emergency card", subtitle: editing && saved.isEmpty ? "Who should we call?" : "For someone helping you. Fill it in with a parent.")
                        .padding(.bottom, Space.xs) // the title block → the first section: 24
                    if editing {
                        EmergencyCardEditor(card: $card)
                    } else if !card.isEmpty {
                        EmergencyCardDisplay(card: card)
                    }
                    Button(editing ? "Save" : "Change") {
                        if editing {
                            finish()
                        }
                        editing.toggle()
                    }
                    .buttonStyle(.primary)
                    VStack(alignment: .leading, spacing: Space.xs) {
                        Text("Only on this phone.")
                            .font(.caption)
                            .foregroundStyle(AppTheme.secondaryText)
                        DisclosureGroup(isExpanded: $showsWidgetHelp) {
                            VStack(alignment: .leading, spacing: Space.xs) {
                                step("lock.fill", "Touch and hold your Lock Screen, then tap Customize.")
                                step("plus.rectangle.on.rectangle", "Tap the area under the time and choose the ATHLE widget Emergency.")
                                step("person.fill.checkmark", "Helpers can then open your card without unlocking your phone.")
                            }
                            .padding(.top, Space.xs)
                        } label: {
                            Text("Show it on your Lock Screen")
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(AppTheme.ink)
                                .frame(minHeight: 44, alignment: .leading)
                        }
                        .tint(AppTheme.secondaryText)
                        Text("Also fill in Medical ID in Apple's Health app. Helpers can open it from a locked phone.")
                            .font(.caption)
                            .foregroundStyle(AppTheme.secondaryText)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(.horizontal, Layout.page)
                .padding(.top, Space.xs)
                .padding(.bottom, Space.xl)
                .containerRelativeFrame(.horizontal)
            }
            .appScreen()
            .sheetBar(onClose: {
                if editing && hasChanges { asksToSave = true } else { discarded = true; dismiss() }
            })
            .confirmationDialog("Save your card?", isPresented: $asksToSave, titleVisibility: .visible) {
                Button("Save") { finish(); dismiss() }
                Button("Don't save", role: .destructive) { discarded = true; dismiss() }
                Button("Keep editing", role: .cancel) {}
            }
            // A swipe down never throws away what was typed: it saves (B184).
            .onDisappear { if editing && !discarded && hasChanges { finish() } }
            .onAppear { prefillName() }
        }
    }

    private func step(_ icon: String, _ text: String) -> some View {
        Label(text, systemImage: icon)
            .font(.footnote)
            .foregroundStyle(AppTheme.secondaryText)
            .fixedSize(horizontal: false, vertical: true)
    }

    /// The clean-up, the file and the widget, in one place for the Save button, the dialog and the swipe.
    private func finish() {
        card = cleaned
        card.save()
        saved = card
        reloadWidgets()
    }

    /// An empty card starts with the athlete's own name.
    private func prefillName() {
        guard card.isEmpty, card.name.isEmpty, let name = prefillName, !name.isEmpty else { return }
        card.name = name
        saved.name = ""
    }

    private func reloadWidgets() {
        #if canImport(WidgetKit)
        WidgetCenter.shared.reloadAllTimelines()
        #endif
    }
}

struct EmergencyCardDisplay: View {
    let card: EmergencyCard

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            if !card.name.isEmpty { field("Name", card.name) }
            if !card.allergies.isEmpty { field("Allergies", card.allergies) }
            if !card.medications.isEmpty { field("Medications", card.medications) }
            if !card.medicalNotes.isEmpty { field("Medical notes", card.medicalNotes) }
            ForEach(card.contacts) { contact in
                let label = contact.relation.isEmpty ? "Call" : tr("Call · \(contact.relation)")
                if let url = Self.callURL(contact.phone) {
                    Link(destination: url) {
                        HStack(spacing: Space.s) {
                            VStack(alignment: .leading, spacing: Space.xxs) {
                                Text(label).font(.footnote.weight(.medium)).foregroundStyle(AppTheme.secondaryText)
                                Text("\(contact.name)  \(contact.phone)").font(.body.weight(.medium)).foregroundStyle(AppTheme.ink)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            Spacer(minLength: 0)
                            Image(systemName: "phone.fill").foregroundStyle(AppTheme.ink).accessibilityHidden(true)
                        }
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    }
                } else {
                    field(label, "\(contact.name)  \(contact.phone)")
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    /// `tel:` with only the digits and a leading plus, so spaces and dashes never break the call.
    static func callURL(_ phone: String) -> URL? {
        let digits = phone.filter { $0.isNumber || $0 == "+" }
        guard digits.filter(\.isNumber).count >= 3 else { return nil }
        return URL(string: "tel:\(digits)")
    }

    private func field(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: Space.xxs) {
            Text(label).font(.footnote.weight(.medium)).foregroundStyle(AppTheme.secondaryText)
            Text(value).font(.body.weight(.medium)).foregroundStyle(AppTheme.ink).fixedSize(horizontal: false, vertical: true)
        }
    }
}

private struct EmergencyCardEditor: View {
    @Binding var card: EmergencyCard

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            // Who to call comes first; its fields are always there, no extra tap (F250).
            Text("Who should we call?")
                .scaledFont(size: 17, weight: .medium, relativeTo: .headline)
                .foregroundStyle(AppTheme.ink)
            ForEach($card.contacts) { $contact in
                VStack(spacing: Space.xs) {
                    input("Name", text: $contact.name)
                    input("Relation (e.g. Mom)", text: $contact.relation)
                    input("Phone", text: $contact.phone, phone: true)
                }
                .padding(.bottom, Space.xs)
            }
            if card.contacts.count < 3 {
                Button(card.contacts.isEmpty ? "Add a person to call" : "Add another contact") { card.contacts.append(EmergencyCard.Contact()) }
                    .buttonStyle(.secondary)
            }
            input("Your name", text: $card.name)
            input("Allergies (e.g. peanuts, penicillin)", text: $card.allergies)
            input("Medications", text: $card.medications)
            input("Anything a helper should know (e.g. asthma, inhaler in bag)", text: $card.medicalNotes)
        }
        .onAppear { if card.contacts.isEmpty { card.contacts.append(EmergencyCard.Contact()) } }
    }

    private func input(_ placeholder: String, text: Binding<String>, phone: Bool = false) -> some View {
        TextField(placeholder, text: text, axis: .vertical)
            .foregroundStyle(AppTheme.ink)
            #if os(iOS)
            .keyboardType(phone ? .phonePad : .default)
            .textContentType(phone ? .telephoneNumber : nil)
            #endif
            .fieldSurface()
    }
}

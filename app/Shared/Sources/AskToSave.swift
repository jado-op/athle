import SwiftUI

extension View {
    /// A page with a Save never throws changes away by itself: a swipe down doesn't close it and its ✕ asks first
    /// (`asking`). With nothing changed it closes like any other page.
    /// - Parameter canSave: false while something needed is missing; then only closing or going on is offered.
    func asksToSave(_ asking: Binding<Bool>, unsaved: Bool, canSave: Bool = true, save: @escaping @MainActor () -> Void,
                    leave: @escaping @MainActor () -> Void) -> some View {
        interactiveDismissDisabled(unsaved)
            .confirmationDialog(AppLanguage.t(canSave ? "Save this first?" : "Close without saving?"), isPresented: asking,
                                titleVisibility: .visible) {
                if canSave { Button("Save", action: save) }
                Button("Don't save", role: .destructive, action: leave)
                Button("Cancel", role: .cancel) {}
            }
    }
}

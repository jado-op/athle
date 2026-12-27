import Foundation

/// F268: the quiet word "Pro" after a label that leads to a paid thing, before the tap, not after.
/// Nothing for Pro users. No lock, no colour: the word is part of the text.
@MainActor
func proTagged(_ title: String) -> String {
    ProAccess.isPro ? title : tr("\(title) Pro")
}

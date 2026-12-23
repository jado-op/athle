import Foundation

/// The two safety lines Tell ATHLE shows before anything else. In their own file so the translation tool finds them (it
/// skips the parser's word lists).
public enum TellSafety {
    public static let head = "Hit your head? Stop training and tell an adult. A doctor clears you to play again."
    public static let emergency = "Fainting, chest pain or trouble breathing: stop now and tell an adult. If it doesn't pass quickly, call the emergency number."
    public static let pain = "Sharp pain, swelling, or pain that gets worse: stop and get it checked."
}

# Hooks from group progress
## B085 DesignSystem.swift DoseFormatter.text (line ~1458)
`let perSide = dose.perSide == true ? " each side" : ""` glues an English piece into tr(). Replace with whole sentences per case, e.g. reps: `dose.perSide == true ? tr("\(sets) of \(countedNoun(dose.reps ?? 0, "rep")) each side") : tr("\(sets) of \(countedNoun(dose.reps ?? 0, "rep"))")`; same for time and "contacts". Keys already exist for the non-side forms.
## B086: done in integration (group live), nothing to do.
## B087 LiveSessionView.swift (REQUIRED, B087 is only fixed with it)
Lines ~242: `.onAppear { voice.onCommand = { applyVoice($0) }; voice.onUnavailable = { show(AppLanguage.t($0)) } }` and replace the `.onChange(of: voice.status)` body by `if status == .listening { show(tr("Say: that was heavy, two more, skip, done.")) }`.
Lines ~466-468 (menu button): delete `let wasListening ...` and `if !wasListening { show(...) }`, keep `voice.toggle()`.
## N074: no hook needed (See exercises already shows "Leaves out what hurts").

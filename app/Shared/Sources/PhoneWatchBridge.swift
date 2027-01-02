#if canImport(WatchConnectivity) && !APP_EXTENSION
import Foundation
import WatchConnectivity
#if os(iOS)
import SwiftData
#endif

/// §16's phone → Watch hand-off. The phone pushes today's plan, the
/// athlete's identity and the session token as application context (the
/// latest value always wins, delivered whenever the Watch next wakes); the
/// Watch keeps it on its own disk so a session works with the phone off.
/// Back to the phone go, queued with transferUserInfo so they arrive even when
/// the phone is asleep or off: the check-ins, the evening reflection, "I have
/// pain", push-up taps, and every finished workout (`WatchSessionSender`, B217).
/// The Watch also syncs workouts straight to the backend; both copies carry the
/// same clientId, so a workout exists once.
public final class PhoneWatchBridge: NSObject, WCSessionDelegate, @unchecked Sendable {
    public static let shared = PhoneWatchBridge()
    public static let payloadDidChange = Notification.Name("PhoneWatchBridge.payloadDidChange")

    public func activate() {
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    public func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        #if os(watchOS)
        if !session.receivedApplicationContext.isEmpty {
            receive(session.receivedApplicationContext)
        }
        // Said while the connection wasn't up: sent now. The phone files each report once.
        if activationState == .activated, session.outstandingUserInfoTransfers.isEmpty,
           let open = WatchPain.pending(WatchTodayPayload.loadFromDevice()), WatchGate.resends(open, now: Date.now.timeIntervalSince1970) {
            var info: [String: Any] = ["day": DayKey.of(Date(timeIntervalSince1970: open.at)), "pain": true, "painAt": open.at,
                                       "painAreas": open.areas.map(\.rawValue).sorted(), "painLevel": PainLevel.some.rawValue]
            if let athlete = open.athlete { info["athleteId"] = athlete }
            session.transferUserInfo(info)
        }
        #endif
    }

    #if os(iOS)
    /// Call whenever today's plan could have changed (week regenerated,
    /// check-in saved, game added).
    @MainActor
    public func sendToday(athlete: Athlete, week: GeneratedWeek?) {
        lastSent = (athlete, week)
        WatchPain.setAthlete(athlete.id)
        let session = WCSession.default
        guard WCSession.isSupported(), session.activationState == .activated,
              session.isPaired, session.isWatchAppInstalled else { return }
        guard let data = try? JSONEncoder().encode(WatchTodayPayload.make(athlete: athlete, week: week)) else { return }
        // With the last log out on this phone, so the Watch hears of it even when it was off then (B172).
        try? session.updateApplicationContext(WatchClear.context.merging(["today": data]) { _, new in new })
    }

    /// B227: the last plan sent, kept so a push-up tap on the phone can send the payload again.
    @MainActor private var lastSent: (athlete: Athlete, week: GeneratedWeek?)?
    @MainActor private var resend: Task<Void, Never>?

    /// B227: call after a push-up tap on the phone (or one counted from the Watch): the Watch and its complication get
    /// the new total within a moment (debounced, so a row of taps sends once).
    @MainActor
    public func pushUpsChanged() {
        resend?.cancel()
        resend = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            // An athlete deleted meanwhile (log out, delete account) has no context any more and must not be read.
            guard !Task.isCancelled, let last = lastSent, last.athlete.modelContext != nil else { return }
            sendToday(athlete: last.athlete, week: last.week)
        }
    }

    public func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any]) {
        // A workout finished on the Watch: a message of its own, without a day (B217).
        if let finished = WatchFinishedSession.read(userInfo) {
            Task { @MainActor in
                guard WatchGate.accepts(from: finished.athleteId, athletes: WatchPain.athletes()) else { return }
                WatchSessionInbox.add(finished)
            }
            return
        }
        guard let day = userInfo["day"] as? String else { return }
        let hardness = userInfo["hardness"] as? Int
        let body = userInfo["body"] as? Int
        let pain = userInfo["pain"] as? Bool ?? false
        let areas = (userInfo["painAreas"] as? [String] ?? []).compactMap(PainArea.init(rawValue:))
        let level = (userInfo["painLevel"] as? String).flatMap(PainLevel.init(rawValue:))
        let pushUps = userInfo["pushUpsTotal"] as? Int
        let checkIn = WatchCheckInInbox.Entry(day: day, userInfo: userInfo)
        let painAt = userInfo["painAt"] as? Double
        let athleteId = userInfo["athleteId"] as? String
        Task { @MainActor in
            // Said by the athlete who was here before: never this one's (S3).
            guard WatchGate.accepts(from: athleteId, athletes: WatchPain.athletes()) else { return }
            if let pushUps { PushUpStore.applyWatch(total: pushUps, on: day); self.pushUpsChanged() }
            if let checkIn { WatchCheckInInbox.add(checkIn) }
            Self.apply(day: day, hardness: hardness, body: body, pain: pain, areas: areas, level: level, painAt: painAt, athleteId: athleteId)
        }
    }

    /// The Watch's answers on the phone: a reflection only when there isn't
    /// one for that day yet; pain only when none is reported.
    @MainActor
    static func apply(day: String, hardness: Int?, body: Int?, pain: Bool, areas: [PainArea] = [], level: PainLevel? = nil,
                      painAt: Double? = nil, athleteId: String? = nil, calendar: Calendar = .current) {
        guard WatchGate.accepts(from: athleteId, athletes: WatchPain.athletes()) else { return }
        let parts = day.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3, let date = calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2])) else { return }
        if hardness != nil || body != nil, MindsetStore.reflection(on: date, calendar: calendar) == nil {
            MindsetStore.saveEvening(hardness: hardness, body: body, practice: nil, wentWell: [], needsWork: [], learned: nil, on: date, calendar: calendar)
        }
        // Where it hurts, said on the Watch: merged into the day's report (a head always wins: pause).
        if pain, painAt.map({ WatchPain.acknowledge($0) }) ?? true {
            // The plan changes now, not at the next app open, and goes back to the Watch (stage 1C).
            defer { NotificationCenter.default.post(name: WeeklyPlan.inputsChanged, object: nil) }
            let existing = PainStore.report(on: date, calendar: calendar)
            let said = areas.isEmpty ? [PainArea.other] : areas
            if existing == nil || !areas.isEmpty {
                // Everything said before stays, "Somewhere else" too, and the higher level wins: the Watch never takes pain back.
                PainStore.set(PainReport.joining(existing, day: day, areas: Set(said), level: level ?? existing?.level ?? .some), on: date, calendar: calendar)
            }
            // A head said on the Watch pauses training like everywhere else (phase 2 §1: every input surface the same).
            if DayStatusStore.pauseForHead(areas) { HealthShare.send(kind: "paused") }
        }
    }

    public func sessionDidBecomeInactive(_ session: WCSession) {}

    public func sessionDidDeactivate(_ session: WCSession) {
        // Switching paired watches: re-activate for the new one.
        session.activate()
    }
    #endif

    #if os(watchOS)
    /// Sends the Watch's evening reflection or a pain flag to the phone.
    public func sendToPhone(day: String, hardness: Int? = nil, body: Int? = nil, pain: Bool = false,
                            painAreas: [PainArea] = [], painLevel: PainLevel? = nil, pushUpsTotal: Int? = nil,
                            checkIn: WatchCheckInInbox.Entry? = nil) {
        // Kept on the wrist first: it counts there whether or not the phone can be reached.
        let plan = WatchTodayPayload.loadFromDevice()
        var painAt: Double?
        if pain { for area in painAreas { painAt = WatchPain.report(area, plan: plan) } }
        guard WCSession.isSupported(), WCSession.default.activationState == .activated else { return }
        var info: [String: Any] = ["day": day, "pain": pain]
        if let checkIn { info.merge(checkIn.userInfo) { _, new in new } }
        if let hardness { info["hardness"] = hardness }
        if let body { info["body"] = body }
        if !painAreas.isEmpty { info["painAreas"] = painAreas.map(\.rawValue) }
        if let painLevel { info["painLevel"] = painLevel.rawValue }
        if let painAt { info["painAt"] = painAt }
        if let athlete = plan?.athleteId { info["athleteId"] = athlete }
        if let pushUpsTotal { info["pushUpsTotal"] = pushUpsTotal }
        WCSession.default.transferUserInfo(info)
    }

    public func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        receive(applicationContext)
    }

    private func receive(_ context: [String: Any]) {
        // Logged out on the phone since: what the last athlete left here goes first (B172).
        WatchClear.receive(context)
        guard let data = context["today"] as? Data,
              let payload = try? JSONDecoder().decode(WatchTodayPayload.self, from: data)
        else { return }
        let before = WatchTodayPayload.loadFromDevice()?.athleteId
        payload.saveOnDevice()
        WatchPain.settle(payload, before: before)
        AppLanguage.adopt(payload.language)
        NotificationCenter.default.post(name: Self.payloadDidChange, object: nil)
    }
    #endif
}

/// Phase 2.7 (context-flow audit): the Watch's morning check-in (sleep, soreness, energy, stress) used to stay on the
/// Watch — the phone planned as if no check-in had happened. Now it travels with the pain flag and waits here until the
/// phone's main screen files it as that day's check-in, only when the phone has none yet (the phone's own wins).
public enum WatchCheckInInbox {
    public struct Entry: Codable, Equatable, Sendable {
        public var day: String
        public var sleepQuality: Int
        public var sleepHours: Double?
        public var soreness: Int
        public var energy: Int
        public var stress: Int
        /// F063: "Are you sick, or told to rest?" (`IllnessAnswer` raw value); nil = not asked (an older Watch).
        public var illness: String?
        /// F063: the items (OneTapCheckIns.itemNames) the Watch did not ask; the phone files them as assumed.
        public var assumed: [String]?

        public init(day: String, sleepQuality: Int, sleepHours: Double?, soreness: Int, energy: Int, stress: Int,
                    illness: String? = nil, assumed: [String]? = nil) {
            self.day = day; self.sleepQuality = sleepQuality; self.sleepHours = sleepHours
            self.soreness = soreness; self.energy = energy; self.stress = stress
            self.illness = illness; self.assumed = assumed
        }

        init?(day: String, userInfo: [String: Any]) {
            guard let sleep = userInfo["ciSleep"] as? Int, let soreness = userInfo["ciSoreness"] as? Int,
                  let energy = userInfo["ciEnergy"] as? Int, let stress = userInfo["ciStress"] as? Int else { return nil }
            self.init(day: day, sleepQuality: sleep, sleepHours: userInfo["ciHours"] as? Double, soreness: soreness, energy: energy, stress: stress,
                      illness: userInfo["ciIllness"] as? String, assumed: userInfo["ciAssumed"] as? [String])
        }

        var userInfo: [String: Any] {
            var info: [String: Any] = ["ciSleep": sleepQuality, "ciSoreness": soreness, "ciEnergy": energy, "ciStress": stress]
            if let sleepHours { info["ciHours"] = sleepHours }
            if let illness { info["ciIllness"] = illness }
            if let assumed { info["ciAssumed"] = assumed }
            return info
        }
    }

    /// MainTabView listens by this same name (it also builds where WatchConnectivity is not compiled in).
    public static let arrived = Notification.Name("WatchCheckInInbox.arrived")
    static let key = "safety.watchCheckIns"

    static var pending: [Entry] {
        get { (UserDefaults.standard.data(forKey: key)).flatMap { try? JSONDecoder().decode([Entry].self, from: $0) } ?? [] }
        set { UserDefaults.standard.set(try? JSONEncoder().encode(Array(newValue.suffix(7))), forKey: key) }
    }

    @MainActor
    static func add(_ entry: Entry) {
        pending = pending.filter { $0.day != entry.day } + [entry]
        // B062: a check-in done on the Watch silences today's phone reminder. transferUserInfo can arrive a day
        // late, so only an entry for today counts.
        if entry.day == DayKey.of(.now) { ReminderScheduler.markDone(checkIn: true) }
        NotificationCenter.default.post(name: arrived, object: nil)
    }

    #if os(iOS)
    /// Files today's Watch check-in when the phone has none for today; older ones are dropped (a check-in describes its
    /// own morning). True when one was filed, so the plan is worked out again.
    @MainActor
    static func apply(athlete: Athlete, context: ModelContext, now: Date = .now, calendar: Calendar = .current) -> Bool {
        let all = pending
        guard !all.isEmpty else { return false }
        pending = []
        let today = DayKey.of(now, calendar: calendar)
        guard let entry = all.last(where: { $0.day == today }) else { return false }
        guard AthleteStats.todaysCheckIn(athlete) == nil else {
            // Checked in on the phone too: its answers stay, but "I'm sick" said on the Watch is never dropped.
            guard entry.illness == IllnessAnswer.yes.rawValue, IllnessStore.answer(on: now, calendar: calendar) != .yes else { return false }
            IllnessStore.set(.yes, on: now, calendar: calendar)
            return true
        }
        let filed = (try? CheckInStore(modelContext: context).submit(
            athlete: athlete, sleepQuality: entry.sleepQuality, sleepHours: entry.sleepHours, soreness: entry.soreness,
            energy: entry.energy, stress: entry.stress, now: now, calendar: calendar)) != nil
        // F063: the illness answer the Watch asked, and the items it did not ask marked as assumed.
        if filed {
            if let raw = entry.illness, let answer = IllnessAnswer(rawValue: raw) { IllnessStore.set(answer, on: now, calendar: calendar) }
            if let assumed = entry.assumed, !assumed.isEmpty {
                OneTapCheckIns.setItems(Set(assumed).intersection(OneTapCheckIns.itemNames), on: now, calendar: calendar)
            }
        }
        return filed
    }
    #endif
}
#endif

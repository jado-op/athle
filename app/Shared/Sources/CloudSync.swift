import CryptoKit
import Foundation
import SwiftData

/// Backs up everything the athlete builds up in the app and shares it
/// across their phones, so a new phone (or a reinstall) comes back exactly
/// as it was: profile, sports, games, saved skill plans, and every
/// setting and bit of progress kept outside SwiftData (Campus XP and
/// lessons, day status, practice days, reminders, tips seen…).
///
/// Each piece is one JSON document on the server (`/sync/state`), last
/// write wins by `updatedAt`; settings are split into small groups
/// (`settings.campus`, `settings.schedule`…) so changes to different
/// things on two phones don't overwrite each other. This device remembers, per document, a hash
/// of what it last synced and when that version was written — a changed
/// hash means "edited here since", so the document gets a fresh timestamp
/// and is pushed; an unchanged one takes the server's copy if the server's
/// is newer. A document this device has never synced (new phone) always
/// takes the server's copy when there is one.
///
/// Check-ins and logged sessions already go up row by row (`SyncQueue`);
/// `restoreRows` brings them back down by `clientId`.
@MainActor
public enum CloudSync {
    // MARK: - What is backed up

    /// UserDefaults keys that belong to the athlete (not to this device).
    static let settingsKeys: Set<String> = [
        "reminderSettings", "home.introSeen", "appTourSeen",
        "libraryOpened", "gameStartMinutes", "weightUnit",
        "freeSportSwitchDates", "season.preSeasonStart",
    ]
    /// Whole families of athlete keys, including ones later features add.
    static let settingsPrefixes = ["campus.", "schedule.", "plans.", "progress.", "profile.", "tip.", "mindset.", "benchmark.", "calendar.", "safety.", "league.", "academyTwin.", "detail."]
    /// The kind of day (sick, training paused after a head injury, away): health, so it travels with the sealed `safety.` group
    /// (Jacob, 2027-01-02). Builds before that kept it in the group "app"; see `DayStatusBackup`.
    nonisolated static func isDayStatus(_ key: String) -> Bool { key.split(separator: ".").first == "dayStatus" && key != "dayStatus" }
    /// Keys of cut features (season goals, off-season program, training
    /// together): no longer backed up or restored, and cleared from this phone.
    static let retiredKeys: Set<String> = ["mindset.goals", "mindset.focusDone", "plans.program", "league.partnerNickname"]

    /// Never backed up, though their name is in a backed-up family: the decision log names pain areas, illness and head
    /// injuries, and its group (`progress`) goes up unsealed. The next backup of that group replaces the copy that has it.
    static let phoneOnlyKeys: Set<String> = [DecisionTraceStore.key]

    static func isSettingKey(_ key: String) -> Bool {
        settingGroup(of: key) != nil
    }

    /// Settings are backed up in small groups (one document each), so a
    /// Campus lesson finished on one phone and practice days changed on
    /// another both survive.
    static func settingGroup(of key: String) -> String? {
        if retiredKeys.contains(key) || phoneOnlyKeys.contains(key) { return nil }
        if isDayStatus(key) { return DayStatusBackup.group }
        if let prefix = settingsPrefixes.first(where: { key.hasPrefix($0) }) { return String(prefix.dropLast()) }
        return settingsKeys.contains(key) ? "app" : nil
    }

    static var settingGroups: [String] { ["app"] + settingsPrefixes.map { String($0.dropLast()) } }

    private nonisolated static let metaKey = "cloud.meta"
    /// What the last upload carried, until its answer is here.
    private nonisolated static let sendingKey = "cloud.sending"
    /// Deletions asked for since the app started: a sync on its way then must not put the document back.
    private static var deletions: [String: Int] = [:]
    private static let lastRowPullKey = "cloud.lastRowPull"
    /// Private groups this phone has never been able to open (no key yet). What the athlete writes meanwhile is joined
    /// with the backup once the key is here.
    private static let waitingForKeyKey = "cloud.waitingForKey"

    private static var waitingForKey: Set<String> {
        get { Set(UserDefaults.standard.stringArray(forKey: waitingForKeyKey) ?? []) }
        set { UserDefaults.standard.set(newValue.sorted(), forKey: waitingForKeyKey) }
    }

    // MARK: - Running a sync

    /// What the last sync couldn't bring to the server although it reached it: a document too large, or private and
    /// without the key, or a deleted workout ("workouts"). Log out asks before it deletes them.
    private(set) static var leftOut: Set<String> = []

    /// Pull, merge and push every document. Quietly does nothing when not
    /// signed in or offline; returns whether it reached the server.
    @discardableResult
    public static func sync(
        athlete: Athlete, context: ModelContext, apiClient: APIClient,
        tokenStore: any TokenStore = KeychainTokenStore(), now: Date = .now
    ) async -> Bool {
        guard !DemoData.isEnabled, let token = try? tokenStore.read(), isStill(athlete, token) else { return false }
        /// nil when the request failed; why is noted for `status`.
        func asked<T: Sendable>(_ request: () async throws -> T) async -> T? {
            do { return try await request() } catch {
                BackupHealth.note(error, sentWith: token, tokenStore: tokenStore, now: now)
                return nil
            }
        }
        retireMealsBackupOnce()
        let workoutsDeleted = await sendSessionDeletes(apiClient: apiClient, tokenStore: tokenStore)
        // Each request suspends: the athlete may have logged out meanwhile, and a deleted one must not be read.
        guard !athlete.isDeleted, athlete.modelContext != nil else { return false }
        // Deletions first ("Delete twin" made offline), so they can't come back.
        for key in deletesWaiting(for: athlete) {
            let sentReset = ResetNumbers.own(key).flatMap { $0 > 0 ? $0 : nil }
            let answer: Int?? = await asked { try await apiClient.deleteState(key, reset: sentReset, sessionToken: token) }
            guard !athlete.isDeleted, athlete.modelContext != nil else { return false }
            if let current = answer {
                // Reset again while this one was on its way: that one still goes.
                if ResetNumbers.own(key) == sentReset { pendingDeletes.removeAll { $0 == key } }
                // Another phone reset it more often: what was made here belongs to a number that is over.
                if let current, let sentReset, current > sentReset, ResetNumbers.own(key) == sentReset {
                    clear(key)
                    ResetNumbers.adopt(current, key)
                }
            } else if key == "meals" {
                // The retired meal log: best effort, tried again next time —
                // it never holds up the rest of the backup.
                continue
            } else {
                return false
            }
        }
        // "Delete twin": a marker (a date, no content) so the athlete's other
        // phones delete their copy too instead of pushing it back.
        if let deletedAt = twinDeletedAt {
            let marker = try? JSONSerialization.data(withJSONObject: ["at": deletedAt.timeIntervalSince1970])
            guard let marker, await asked({ try await apiClient.pushState([twinMarkerKey: .init(json: marker, updatedAt: deletedAt)], sessionToken: token) }) != nil
            else { return false }
            // Logged out meanwhile: this account's deletion must not count for the next one on this phone.
            guard !athlete.isDeleted, athlete.modelContext != nil else { return false }
            twinDeletedAt = nil
            // This phone's own deletion is done here already; what was made since belongs to a new twin.
            twinMarkerDone = max(twinMarkerDone ?? .distantPast, deletedAt)
        }
        let deletionsBefore = deletions
        guard let backup = await asked({ try await apiClient.fetchBackup(sessionToken: token) }) else { return false }
        var remote = backup.states
        // The fetch suspended; the athlete may have logged out meanwhile.
        guard !athlete.isDeleted, athlete.modelContext != nil else { return false }

        var meta = loadMeta()
        // Deleted on another phone after this one last synced its twin: delete it here too.
        // Once per marker: it stays on the server for the athlete's other phones, so without remembering it every later
        // sync deleted a twin that was created again (Project Zero N1).
        // Also when a new twin is on the server already: an old copy here must never go up over it. A guest who just
        // signed in made this phone's twin themselves: it stays. (The server keeps milliseconds.)
        var guest = GuestMerge.pending()
        if let marker = remote[twinMarkerKey],
           marker.updatedAt.timeIntervalSince(twinMarkerDone ?? .distantPast) > 0.01 {
            if guest?.done.contains(twinKey) ?? true, (meta[twinKey]?.updatedAt ?? .distantPast) < marker.updatedAt {
                AcademyStore.delete()
                meta[twinKey] = nil
                SyncBase.forget(twinKey)
            }
            twinMarkerDone = marker.updatedAt
        }
        for (key, current) in backup.resets ?? [:] where resettable.contains(key) && !pendingDeletes.contains(key) {
            let own = ResetNumbers.own(key)
            if let own, own > current {
                // The server came back from an older backup and forgot a reset: it hears of it again, then this phone's copy goes up.
                guard let answer = await asked({ try await apiClient.deleteState(key, reset: own, sessionToken: token) }),
                      !athlete.isDeleted, athlete.modelContext != nil else { return false }
                guard answer == own else { return false }
                remote[key] = nil
                meta[key] = nil
            } else if current > (own ?? 0) {
                // Reset on another phone. What a guest made, or what never was in this backup, isn't what was reset.
                let mine = own == nil && (guest.map { !$0.done.contains(key) } ?? false || meta[key] == nil)
                if !mine {
                    clear(key)
                    meta[key] = nil
                }
                ResetNumbers.adopt(current, key)
            } else if own == nil {
                ResetNumbers.adopt(current, key)
            }
        }
        if guest?.gameIDs.isEmpty == true, let theirs = remote["competitions"] {
            guest?.gameIDs = GuestMerge.sameGames(phone: export("competitions", athlete: athlete, now: now), account: theirs.json)
        }
        // One key seals every private group. While any of them is on the server sealed, this phone waits for that key: a new
        // one under the same Keychain name could replace it on all the athlete's phones, and nothing sealed would open again.
        let anySealed = remote.values.contains { CloudSeal.isEnvelope($0.json) }
        var toPush: [String: APIClient.SyncedDoc] = [:]
        var waiting = waitingForKey
        let sending = loadMeta(sendingKey)
        var missed: Set<String> = []
        if !workoutsDeleted { missed.insert("workouts") }
        func notReadable(_ key: String, _ local: Data) {
            if meta[key] == nil { waiting.insert(key) }
            if local != Data("{}".utf8), meta[key]?.hash != digest(local) { missed.insert(key) }
        }
        let sealedDayStatus = takeOverDayStatus(remote, appKnown: meta["settings.app"]?.updatedAt)
        for (key, local) in exportAll(athlete: athlete, now: now) {
            // Private groups go up sealed (CloudSeal); without a key they stay on this phone.
            let seals = CloudSeal.isSealed(documentKey: key, onServer: remote[key]?.json)
            let sealKey = seals ? CloudSeal.key(createIfMissing: !anySealed) : nil
            if seals, sealKey == nil {
                notReadable(key, local)
                continue
            }
            var server = remote[key]
            var serverIsPlain = false
            if let sealKey, let stored = server {
                if CloudSeal.isEnvelope(stored.json) {
                    // Sealed with a key this phone doesn't have: leave it alone.
                    guard let plain = CloudSeal.open(stored.json, key: sealKey) else {
                        notReadable(key, local)
                        continue
                    }
                    server = .init(json: plain, updatedAt: stored.updatedAt)
                } else {
                    serverIsPlain = true
                }
            }
            // "Delete twin" tapped while the server was answering: what it sent is the deleted twin, not a backup.
            if key == twinKey, let stored = server, stored.updatedAt <= twinGoneSince { server = nil }
            // The same for any document deleted since the server was asked.
            if deletions[key] != deletionsBefore[key] { server = nil }
            // Nothing private to keep: don't create an (empty) backup.
            if sealKey != nil, server == nil, local == Data("{}".utf8) { meta[key] = nil; continue }
            // A guest signed in to an account that has this too: both together, never one over the other (B181).
            if let pending = guest, !pending.done.contains(key), let stored = server,
               let both = GuestMerge.merged(key, phone: local, account: stored.json, gameIDs: pending.gameIDs) {
                apply(key, both, athlete: athlete, context: context, now: now)
                meta[key] = nil
                toPush[key] = .init(json: export(key, athlete: athlete, now: now),
                                    updatedAt: max(now, stored.updatedAt.addingTimeInterval(0.01)))
                continue
            }
            // Written here while the key was missing, or before the first sync on a new phone got through: joined the same way,
            // never replaced by the backup. Sports and profile are what setting up asked again: there the account's copy counts.
            if meta[key] == nil, sending[key] == nil, waiting.contains(key) || !["sports", "profile"].contains(key), ![Data("{}".utf8), Data("[]".utf8)].contains(local), let stored = server,
               let both = GuestMerge.merged(key, phone: local, account: stored.json) {
                apply(key, both, athlete: athlete, context: context, now: now)
                // The server's copy is in here now: an upload that fails leaves the rest an edit.
                meta[key] = joined(key, stored)
                toPush[key] = .init(json: export(key, athlete: athlete, now: now),
                                    updatedAt: max(now, stored.updatedAt.addingTimeInterval(0.01)))
                continue
            }
            let hash = digest(local)
            var known = meta[key]
            if key == "settings.app", let stored = server, DayStatusBackup.isIn(stored.json) {
                // From before the day status was sealed. That it isn't in this document any more is no edit of the athlete's, and the
                // earlier copy is replaced now.
                if let old = known, old.hash != hash, old.hash == digest(DayStatusBackup.olderCopy(of: local)) { known = Meta(hash: hash, updatedAt: old.updatedAt) }
                serverIsPlain = true
            }
            // Our last upload arrived, only its answer got lost: the server's copy is this phone's own.
            // Or another phone wrote after it: then only what was typed here since is an edit. Older than ours: it never arrived,
            // and what was known before still counts.
            if let sent = sending[key], let server {
                let ahead = server.updatedAt.timeIntervalSince(sent.updatedAt)
                if abs(ahead) < 0.002 {
                    known = Meta(hash: sent.hash, updatedAt: server.updatedAt)
                } else if ahead > 0 || (known == nil && sent.hash != hash) {
                    known = sent
                }
            }
            // Edited here and on another phone since both were the same: both edits, not the later copy.
            if let known, known.hash != hash, let server, server.updatedAt.timeIntervalSince(known.updatedAt) > 0.001,
               let base = SyncBase.copy(key, digest: known.hash), let both = ThreeWayMerge.merged(key: key, base: base, mine: local, theirs: server.json) {
                apply(key, both, athlete: athlete, context: context, now: now)
                // The server's copy is in here now; what is more than that goes up.
                meta[key] = joined(key, server)
                toPush[key] = .init(json: export(key, athlete: athlete, now: now),
                                    updatedAt: max(now, server.updatedAt.addingTimeInterval(0.01)))
                continue
            }
            var localStamp: Date? = known.map { $0.hash == hash ? $0.updatedAt : now }
            // Edited on top of the very copy the server has: newer, whatever this phone's clock says. Nobody else wrote since.
            if let known, known.hash != hash, let server, server.updatedAt.timeIntervalSince(known.updatedAt) < 0.001 {
                localStamp = max(now, server.updatedAt.addingTimeInterval(0.01))
            }
            if let server, localStamp.map({ server.updatedAt > $0 }) ?? true {
                // A new phone, or another phone saved a newer copy: take it.
                apply(key, server.json, athlete: athlete, context: context, now: now)
                meta[key] = settled(key, server, athlete: athlete, now: now)
            } else if let stamp = localStamp ?? (server == nil ? now : nil), server.map({ stamp > $0.updatedAt }) ?? true {
                toPush[key] = .init(json: local, updatedAt: stamp)
            } else if let localStamp {
                meta[key] = Meta(hash: hash, updatedAt: localStamp)
                SyncBase.remember(key, local)
            }
            if serverIsPlain, toPush[key] == nil, let stored = server {
                // Backed up before sealing existed: replace it with a sealed copy.
                toPush[key] = .init(json: export(key, athlete: athlete, now: now),
                                    updatedAt: max(now, stored.updatedAt.addingTimeInterval(0.01)))
            }
        }
        // The earlier copy of the day status stays where it is until the sealed one can take its place.
        if !sealedDayStatus, toPush.removeValue(forKey: "settings.app") != nil { missed.insert("settings.app") }
        try? context.save()
        saveMeta(meta)
        // Settled above: an upload noted once must not speak for a later copy.
        saveMeta(sending.filter { missed.contains($0.key) }, sendingKey)
        waitingForKey = waiting.subtracting(meta.keys)
        // Kept until every document is up: a lost connection merges again, it never replaces.
        if let guest, GuestMerge.pending() != nil { GuestMerge.setPending(guest) }

        leftOut = missed
        guard !toPush.isEmpty else {
            finishGuestMerge(meta, remote: remote)
            BackupHealth.reached(complete: leftOut.isEmpty && !rowsWait(athlete), now: now)
            return true
        }
        var outgoing: [String: APIClient.SyncedDoc] = [:]
        for (key, value) in toPush {
            var doc = value
            if backup.resets != nil { doc.reset = ResetNumbers.own(key) }
            if CloudSeal.isSealed(documentKey: key, onServer: remote[key]?.json) {
                guard let sealKey = CloudSeal.key(createIfMissing: false), let sealed = CloudSeal.seal(doc.json, key: sealKey) else {
                    leftOut.insert(key)
                    continue
                }
                outgoing[key] = .init(json: sealed, updatedAt: doc.updatedAt, reset: doc.reset)
            } else {
                outgoing[key] = doc
            }
        }
        // Noted before it goes: if the answer never comes, the next sync knows its own upload.
        saveMeta(toPush.filter { outgoing[$0.key] != nil }.mapValues { Meta(hash: digest($0.json), updatedAt: $0.updatedAt) }, sendingKey)
        for (key, doc) in toPush where outgoing[key] != nil { SyncBase.noteSent(key, doc.json) }
        guard let returned = await asked({ try await apiClient.pushState(outgoing, sessionToken: token) }) else { return false }
        guard !athlete.isDeleted, athlete.modelContext != nil else { return false }
        var winners: [String: APIClient.SyncedDoc] = [:]
        for (key, doc) in returned {
            if CloudSeal.isSealed(documentKey: key), CloudSeal.isEnvelope(doc.json) {
                guard let sealKey = CloudSeal.key(createIfMissing: false), let plain = CloudSeal.open(doc.json, key: sealKey) else { continue }
                winners[key] = .init(json: plain, updatedAt: doc.updatedAt)
            } else if CloudSeal.isEnvelope(doc.json) {
                // Sealed by a newer build (`CloudSeal.sealsMoreGroups`).
                guard let sealKey = CloudSeal.key(createIfMissing: false), let plain = CloudSeal.open(doc.json, key: sealKey) else { continue }
                winners[key] = .init(json: plain, updatedAt: doc.updatedAt)
            } else {
                winners[key] = doc
            }
        }
        if let sent = toPush[twinKey], sent.updatedAt <= twinGoneSince {
            // Deleted while this upload was on its way: it may have put the twin back, so it is deleted again.
            toPush[twinKey] = nil
            meta[twinKey] = nil
            SyncBase.forget(twinKey)
            if !pendingDeletes.contains(twinKey) { pendingDeletes.append(twinKey) }
        }
        for (key, sent) in toPush where outgoing[key] != nil {
            // Reset while this was on its way: the deletion waiting takes care of what arrived, and nothing of it comes back here.
            if pendingDeletes.contains(key) || outgoing[key]?.reset.map({ $0 != ResetNumbers.own(key) }) ?? false {
                meta[key] = nil
                continue
            }
            guard let winner = winners[key] else {
                leftOut.insert(key)
                continue
            }
            if winner.updatedAt.timeIntervalSince(sent.updatedAt) > 0.001 {
                // A guest's copy that isn't merged yet: the next sync merges with the newer one.
                let unmerged = guest.map { !$0.done.contains(key) } ?? false
                if unmerged || (waiting.contains(key) && meta[key] == nil) {
                    leftOut.insert(key)
                    continue
                }
                // Another phone wrote a newer copy between our pull and push.
                let local = export(key, athlete: athlete, now: now)
                if let known = meta[key], known.hash != digest(local), let base = SyncBase.copy(key, digest: known.hash),
                   let both = ThreeWayMerge.merged(key: key, base: base, mine: local, theirs: winner.json) {
                    apply(key, both, athlete: athlete, context: context, now: now)
                    meta[key] = joined(key, winner)
                    continue
                }
                apply(key, winner.json, athlete: athlete, context: context, now: now)
                meta[key] = settled(key, winner, athlete: athlete, now: now)
            } else {
                // Ours won. Remember the server's own timestamp (it keeps
                // milliseconds), so the next sync sees the two as equal.
                meta[key] = Meta(hash: digest(sent.json), updatedAt: winner.updatedAt)
                SyncBase.remember(key, sent.json)
            }
        }
        finishGuestMerge(meta, remote: remote)
        try? context.save()
        saveMeta(meta)
        saveMeta([:], sendingKey)
        waitingForKey = waiting.subtracting(meta.keys)
        BackupHealth.reached(complete: leftOut.isEmpty && !rowsWait(athlete), now: now)
        return true
    }

    /// This phone's athlete is still here, and the sign-in is theirs. One of another account sends and brings nothing.
    private static func isStill(_ athlete: Athlete, _ token: String) -> Bool {
        guard !athlete.isDeleted, athlete.modelContext != nil else { return false }
        guard SignInToken.belongs(token, to: athlete.id) else {
            BackupHealth.note(.otherAccount)
            return false
        }
        return true
    }

    /// What the athlete can be told about the backup. Compares everything on the phone with what was last saved, so it is
    /// for a page that opens, not for every redraw.
    public static func status(athlete: Athlete, tokenStore: any TokenStore = KeychainTokenStore(), now: Date = .now) -> BackupStatus {
        guard !athlete.isGuest else { return .noAccount }
        return .read(.load(), hasAccount: true, hasSignIn: (try? tokenStore.read()) != nil, unsent: hasUnsent(athlete, now: now), now: now)
    }

    private static func rowsWait(_ athlete: Athlete) -> Bool {
        athlete.sessions.contains { $0.syncedAt == nil && $0.endedAt != nil } || athlete.checkIns.contains { $0.syncedAt == nil }
    }

    /// Something here isn't on the server yet: a workout, a check-in, a deletion, or a document edited since.
    static func hasUnsent(_ athlete: Athlete, now: Date = .now) -> Bool {
        if !leftOut.isEmpty || !sessionDeletes.isEmpty || pendingDeletes.contains(where: { $0 != "meals" }) || twinDeletedAt != nil { return true }
        if rowsWait(athlete) { return true }
        let meta = loadMeta()
        // "summary" is worked out from the rest and changes by itself every Monday.
        return exportAll(athlete: athlete, now: now).contains { key, local in
            key != "summary" && meta[key]?.hash != digest(local) && !(meta[key] == nil && local == Data("{}".utf8))
        }
    }

    /// What this phone holds after taking `doc`. When it kept a day status the copy didn't know, that is an edit: it goes up next.
    private static func settled(_ key: String, _ doc: APIClient.SyncedDoc, athlete: Athlete, now: Date) -> Meta {
        let kept = key == DayStatusBackup.documentKey && DayStatusBackup.isHere() && !DayStatusBackup.isIn(doc.json)
        let here = export(key, athlete: athlete, now: now)
        SyncBase.remember(key, here)
        return Meta(hash: kept ? "" : digest(here), updatedAt: doc.updatedAt)
    }

    /// What both documents say about the day status, before anything of this phone is compared with them. False: it is still
    /// in the general settings there and can't be sealed yet, because the key isn't on this phone.
    private static func takeOverDayStatus(_ remote: [String: APIClient.SyncedDoc], appKnown: Date?) -> Bool {
        func values(_ json: Data) -> [String: SettingValue] { (try? JSONDecoder().decode([String: SettingValue].self, from: json)) ?? [:] }
        let key = CloudSeal.key(createIfMissing: false)
        if let safety = remote[DayStatusBackup.documentKey] {
            if CloudSeal.isEnvelope(safety.json) {
                if let key, let plain = CloudSeal.open(safety.json, key: key) { DayStatusBackup.takeOver(sealed: values(plain)) }
            } else {
                DayStatusBackup.takeOver(sealed: values(safety.json))
            }
        } else {
            DayStatusBackup.takeOver(sealed: nil)
        }
        guard let app = remote["settings.app"], DayStatusBackup.isIn(app.json) else { return true }
        if app.updatedAt.timeIntervalSince(appKnown ?? .distantPast) > 0.001 { DayStatusBackup.adopt(fromOlderCopy: values(app.json)) }
        return key != nil || !remote.values.contains { CloudSeal.isEnvelope($0.json) }
    }

    /// The server's copy as the one the next edit is compared with.
    private static func joined(_ key: String, _ doc: APIClient.SyncedDoc) -> Meta {
        SyncBase.remember(key, doc.json)
        return Meta(hash: digest(doc.json), updatedAt: doc.updatedAt)
    }

    /// Documents both sides now agree on are merged for good; the rest (a sealed one whose key isn't here yet) wait.
    private static func finishGuestMerge(_ meta: [String: Meta], remote: [String: APIClient.SyncedDoc]) {
        guard var guest = GuestMerge.pending() else { return }
        guest.done.formUnion(meta.keys)
        let waits = documentKeys.contains { remote[$0] != nil && $0 != "summary" && !guest.done.contains($0) }
        GuestMerge.setPending(waits ? guest : nil)
    }

    /// Brings logged sessions and check-ins down from the server and adds
    /// any this phone doesn't have (matched by `clientId`, marked synced so
    /// they're never pushed back). `full` fetches everything — a new phone;
    /// otherwise only the last two weeks, at most every few hours, so a
    /// workout logged on another phone shows up here too.
    public static func restoreRows(
        athlete: Athlete, context: ModelContext, apiClient: APIClient, full: Bool,
        tokenStore: any TokenStore = KeychainTokenStore(), now: Date = .now
    ) async {
        guard !DemoData.isEnabled, let token = try? tokenStore.read(), isStill(athlete, token) else { return }
        let defaults = UserDefaults.standard
        let last = defaults.object(forKey: lastRowPullKey) as? Date
        // A time ahead of now is from a clock that was wrong: it doesn't count.
        if !full, let last, last <= now, now.timeIntervalSince(last) < 4 * 3600 { return }
        // Never pulled on this phone (the restore's own pull was cut off): everything, not only two weeks.
        // Two weeks before the last fetch, not before today: a phone that lay in a drawer gets everything it missed.
        let since = full ? nil : last.flatMap { Calendar.current.date(byAdding: .day, value: -14, to: min($0, now)) }

        guard let checkIns = try? await apiClient.fetchCheckIns(since: since, sessionToken: token),
              let sessions = try? await apiClient.fetchSessions(since: since, sessionToken: token),
              !athlete.isDeleted, athlete.modelContext != nil else { return }
        mergeCheckIns(checkIns, into: athlete, context: context, now: now)
        mergeSessions(sessions, into: athlete, context: context, now: now)
        // Deleted here, but the server still has it (an upload crossed the deletion, the Watch sent it later): once more.
        let discarded = Set(discardedSessionIDs)
        for row in sessions where discarded.contains(row.clientId) { queueSessionDelete(row.clientId) }
        // A new phone isn't a new athlete: easier weeks and the first-week letter count from their real start (F295).
        let earliest = (athlete.sessions.map(\.startedAt) + athlete.checkIns.map(\.date)).min()
        if let earliest, earliest < athlete.createdAt { athlete.createdAt = earliest }
        try? context.save()
        defaults.set(now, forKey: lastRowPullKey)
    }

    // MARK: - Rows

    static func mergeCheckIns(_ remote: [APIClient.RemoteCheckIn], into athlete: Athlete, context: ModelContext, now: Date, calendar: Calendar = .current) {
        let known = Set(athlete.checkIns.map(\.clientId))
        for row in remote where !known.contains(row.clientId) {
            guard let date = day(row.date, calendar: calendar) else { continue }
            // One check-in per day: a local one for the same day wins.
            if athlete.checkIns.contains(where: { calendar.isDate($0.date, inSameDayAs: date) }) { continue }
            let checkIn = CheckIn(
                date: date, sleepQuality: row.sleepQuality, sleepHours: row.sleepHours, soreness: row.soreness,
                sorenessAreas: row.sorenessAreas ?? [], energy: row.energy, stress: row.stress,
                readinessBand: row.readinessBand.flatMap(ReadinessBand.init(rawValue:)), readinessZ: row.readinessZ,
                clientId: row.clientId, athlete: athlete
            )
            checkIn.syncedAt = now
            context.insert(checkIn)
        }
    }

    private static let discardedSessionsKey = "cloud.discardedSessions"

    static var discardedSessionIDs: [String] { UserDefaults.standard.stringArray(forKey: discardedSessionsKey) ?? [] }

    /// A workout the athlete discarded: never brought back by a restore.
    static func discard(sessionClientId: String) {
        var ids = UserDefaults.standard.stringArray(forKey: discardedSessionsKey) ?? []
        if !ids.contains(sessionClientId) { ids.append(sessionClientId) }
        UserDefaults.standard.set(Array(ids.suffix(200)), forKey: discardedSessionsKey)
        // Without an account nothing was ever uploaded.
        if (try? KeychainTokenStore().read()) != nil { queueSessionDelete(sessionClientId) }
    }

    private static let sessionDeletesKey = "cloud.sessionDeletes"

    /// Deleted workouts the server hasn't confirmed yet: sent at once when online, else first thing in the next sync.
    private static var sessionDeletes: [String] {
        get { UserDefaults.standard.stringArray(forKey: sessionDeletesKey) ?? [] }
        set { UserDefaults.standard.set(newValue, forKey: sessionDeletesKey) }
    }

    private static func queueSessionDelete(_ clientId: String) {
        if !sessionDeletes.contains(clientId) { sessionDeletes = Array((sessionDeletes + [clientId]).suffix(200)) }
    }

    /// Returns whether none is left. Saying it twice is harmless. One the server refuses is dropped, one it can't do now
    /// waits; neither ever holds up the others or the backup.
    @discardableResult
    static func sendSessionDeletes(apiClient: APIClient, tokenStore: any TokenStore = KeychainTokenStore()) async -> Bool {
        guard !DemoData.isEnabled, let token = try? tokenStore.read() else { return false }
        for clientId in sessionDeletes {
            do {
                try await apiClient.deleteSession(clientId: clientId, sessionToken: token)
            } catch APIClient.APIError.http(let status, _) {
                if HealthOutbox.answer(status: status) == .later {
                    if status >= 500 { continue }
                    return false
                }
            } catch {
                return false
            }
            sessionDeletes.removeAll { $0 == clientId }
        }
        return sessionDeletes.isEmpty
    }

    static func mergeSessions(_ remote: [APIClient.RemoteSession], into athlete: Athlete, context: ModelContext, now: Date) {
        let known = Set(athlete.sessions.map(\.clientId)).union(UserDefaults.standard.stringArray(forKey: discardedSessionsKey) ?? [])
        for row in remote where !known.contains(row.clientId) {
            // An empty open workout uploaded by an older app: not a real session.
            guard row.endedAt != nil || !row.sets.isEmpty else { continue }
            guard let startedAt = APIClient.parseTimestamp(row.startedAt) else { continue }
            let session = Session(
                startedAt: startedAt, endedAt: row.endedAt.flatMap(APIClient.parseTimestamp),
                sessionRPE: row.sessionRPE, minutes: row.minutes,
                source: SessionSource(rawValue: row.source) ?? .phone,
                healthKitWorkoutId: row.healthKitWorkoutId, notes: row.notes,
                clientId: row.clientId, syncedAt: now, athlete: athlete
            )
            context.insert(session)
            for set in row.sets {
                context.insert(SetLog(
                    itemSlug: set.itemSlug, setIndex: set.setIndex, reps: set.reps, weightKg: set.weightKg,
                    seconds: set.seconds, distanceM: set.distanceM, contacts: set.contacts, side: set.side,
                    clientId: set.clientId, session: session
                ))
            }
        }
    }

    private static func day(_ string: String, calendar: Calendar) -> Date? {
        let parts = string.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        return calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2]))
    }

    // MARK: - Documents

    struct ProfileDoc: Codable, Equatable {
        var displayName: String?
        var birthDate: Date
        var unitSystem: String
        var trainsUnderCoach: Bool
        var equipmentAvailable: [String]
    }

    struct SportDoc: Codable, Equatable {
        var id: String
        var sportSlug: String
        var positionSlug: String?
        var formatSlug: String?
        var seasonStart: Date
        var seasonEnd: Date
        var isPrimary: Bool
    }

    struct CompetitionDoc: Codable, Equatable {
        var id: String
        var sportSlug: String
        var date: Date
        var kind: String
        var isHome: Bool
        var notes: String?
    }

    struct SkillBlockDoc: Codable, Equatable {
        var id: String
        var sportSlug: String
        var skillSlug: String
        var targetDate: Date
        var generatedAt: Date
        var seed: String
    }

    /// A UserDefaults value in JSON: what `@AppStorage` and the stores here write.
    enum SettingValue: Codable, Equatable {
        case bool(Bool)
        case number(Double)
        case string(String)
        case strings([String])
        case numbers([Double])
        case data(Data)

        init?(_ object: Any) {
            switch object {
            case let data as Data: self = .data(data)
            case let string as String: self = .string(string)
            case let number as NSNumber:
                if CFGetTypeID(number) == CFBooleanGetTypeID() { self = .bool(number.boolValue) }
                else if number.doubleValue.isFinite { self = .number(number.doubleValue) }
                else { return nil }
            case let strings as [String]: self = .strings(strings)
            case let numbers as [NSNumber] where numbers.allSatisfy({ $0.doubleValue.isFinite }): self = .numbers(numbers.map(\.doubleValue))
            default: return nil
            }
        }

        /// The value to put back into UserDefaults — whole numbers as Int so
        /// `integer(forKey:)` and `array(forKey:) as? [Int]` still work.
        var object: Any {
            switch self {
            case .bool(let value): return value
            case .number(let value): return Self.whole(value) ?? value
            case .string(let value): return value
            case .strings(let value): return value
            case .numbers(let values):
                let ints = values.compactMap(Self.whole)
                return ints.count == values.count ? ints as Any : values as Any
            case .data(let value): return value
            }
        }

        private static func whole(_ value: Double) -> Int? {
            value.rounded() == value && abs(value) < 9e15 ? Int(value) : nil
        }

        private enum CodingKeys: String, CodingKey { case bool, number, string, strings, numbers, data }

        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            if let v = try c.decodeIfPresent(Bool.self, forKey: .bool) { self = .bool(v) }
            else if let v = try c.decodeIfPresent(Double.self, forKey: .number) { self = .number(v) }
            else if let v = try c.decodeIfPresent(String.self, forKey: .string) { self = .string(v) }
            else if let v = try c.decodeIfPresent([String].self, forKey: .strings) { self = .strings(v) }
            else if let v = try c.decodeIfPresent([Double].self, forKey: .numbers) { self = .numbers(v) }
            else { self = .data(try c.decode(Data.self, forKey: .data)) }
        }

        func encode(to encoder: Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            switch self {
            case .bool(let v): try c.encode(v, forKey: .bool)
            case .number(let v): try c.encode(v, forKey: .number)
            case .string(let v): try c.encode(v, forKey: .string)
            case .strings(let v): try c.encode(v, forKey: .strings)
            case .numbers(let v): try c.encode(v, forKey: .numbers)
            case .data(let v): try c.encode(v, forKey: .data)
            }
        }
    }

    static var documentKeys: [String] {
        ["profile", "sports", "competitions", "skillBlocks", "summary"] + settingGroups.map { "settings.\($0)" }
    }

    static func exportAll(athlete: Athlete, now: Date) -> [String: Data] {
        Dictionary(uniqueKeysWithValues: documentKeys.map { ($0, export($0, athlete: athlete, now: now)) })
    }

    static func export(_ key: String, athlete: Athlete, now: Date) -> Data {
        switch key {
        case "profile":
            return encode(ProfileDoc(
                // The first name stays on this phone (it's only for the greeting).
                displayName: nil, birthDate: athlete.birthDate, unitSystem: athlete.unitSystem.rawValue,
                trainsUnderCoach: athlete.trainsUnderCoach, equipmentAvailable: athlete.equipmentAvailable.sorted()
            ))
        case "sports":
            return encode(athlete.sports.sorted { $0.id < $1.id }.map {
                SportDoc(id: $0.id, sportSlug: $0.sportSlug, positionSlug: $0.positionSlug, formatSlug: $0.formatSlug,
                         seasonStart: $0.seasonStart, seasonEnd: $0.seasonEnd, isPrimary: $0.isPrimary)
            })
        case "competitions":
            return encode(athlete.competitions.sorted { $0.id < $1.id }.map {
                CompetitionDoc(id: $0.id, sportSlug: $0.sportSlug, date: $0.date, kind: $0.kind.rawValue, isHome: $0.isHome, notes: $0.notes)
            })
        case "skillBlocks":
            return encode(athlete.skillBlocks.sorted { $0.id < $1.id }.map {
                SkillBlockDoc(id: $0.id, sportSlug: $0.sportSlug, skillSlug: $0.skillSlug, targetDate: $0.targetDate,
                              generatedAt: $0.generatedAt, seed: $0.seed)
            })
        case "summary":
            return encode(weekSummary(athlete: athlete, now: now))
        default:
            return encode(exportSettings(group: String(key.dropFirst("settings.".count))))
        }
    }

    /// This week in numbers, for the parent summary page (only numbers —
    /// never anything the athlete wrote). Read by the server, never applied
    /// back onto a phone.
    struct WeekSummaryDoc: Codable, Equatable {
        var week: String
        var campusLessons: Int
        var reflections: Int
        /// Season goals were cut: always nil now (the parent page hides the line).
        var focusDone: Int?
        var focusTotal: Int?
        var testHeadline: String?
    }

    static func weekSummary(athlete: Athlete, now: Date) -> WeekSummaryDoc {
        let tests = BenchmarkCatalog.tests(for: athlete.activeSport?.sportSlug)
        return WeekSummaryDoc(
            week: CampusLog.weekKey(now),
            campusLessons: CampusLog.lessons(inWeekOf: now),
            reflections: MindsetStore.reflectionDays(inWeekOf: now),
            focusDone: nil,
            focusTotal: nil,
            testHeadline: BenchmarkMath.headline(BenchmarkStore.results, tests: tests)
        )
    }

    static func exportSettings(group: String, _ defaults: UserDefaults = .standard) -> [String: SettingValue] {
        var out: [String: SettingValue] = [:]
        let stored = defaults.dictionaryRepresentation().filter { settingGroup(of: $0.key) == group && !BackupDictionaries.isPack($0.key) }
        for (key, value) in stored {
            if let setting = SettingValue(value) { out[key] = setting }
        }
        if let pack = BackupDictionaries.pack(stored) { out[BackupDictionaries.key(group: group)] = .data(pack) }
        if group == DayStatusBackup.group, DayStatusBackup.isHere(defaults) { out[DayStatusBackup.marker] = .bool(true) }
        return out
    }

    static func apply(_ key: String, _ json: Data, athlete: Athlete, context: ModelContext, now: Date) {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .secondsSince1970
        switch key {
        case "profile":
            guard let doc = try? decoder.decode(ProfileDoc.self, from: json) else { return }
            if let name = doc.displayName { athlete.displayName = name }
            athlete.birthDate = doc.birthDate
            athlete.unitSystem = UnitSystem(rawValue: doc.unitSystem) ?? athlete.unitSystem
            athlete.trainsUnderCoach = doc.trainsUnderCoach
            athlete.equipmentAvailable = doc.equipmentAvailable
        case "sports":
            guard let docs = try? decoder.decode([SportDoc].self, from: json) else { return }
            let ids = Set(docs.map(\.id))
            for sport in athlete.sports where !ids.contains(sport.id) { context.delete(sport) }
            for doc in docs {
                if let sport = athlete.sports.first(where: { $0.id == doc.id }) {
                    sport.sportSlug = doc.sportSlug
                    sport.positionSlug = doc.positionSlug
                    sport.formatSlug = doc.formatSlug
                    sport.seasonStart = doc.seasonStart
                    sport.seasonEnd = doc.seasonEnd
                    sport.isPrimary = doc.isPrimary
                } else {
                    context.insert(AthleteSport(
                        id: doc.id, sportSlug: doc.sportSlug, positionSlug: doc.positionSlug, formatSlug: doc.formatSlug,
                        seasonStart: doc.seasonStart, seasonEnd: doc.seasonEnd, isPrimary: doc.isPrimary, athlete: athlete
                    ))
                }
            }
        case "competitions":
            guard let docs = try? decoder.decode([CompetitionDoc].self, from: json) else { return }
            let ids = Set(docs.map(\.id))
            for competition in athlete.competitions where !ids.contains(competition.id) { context.delete(competition) }
            for doc in docs {
                let kind = CompetitionKind(rawValue: doc.kind) ?? .game
                if let existing = athlete.competitions.first(where: { $0.id == doc.id }) {
                    existing.sportSlug = doc.sportSlug
                    existing.date = doc.date
                    existing.kind = kind
                    existing.isHome = doc.isHome
                    existing.notes = doc.notes
                } else {
                    context.insert(Competition(id: doc.id, sportSlug: doc.sportSlug, date: doc.date, kind: kind,
                                               isHome: doc.isHome, notes: doc.notes, athlete: athlete))
                }
            }
        case "skillBlocks":
            guard let docs = try? decoder.decode([SkillBlockDoc].self, from: json) else { return }
            let ids = Set(docs.map(\.id))
            for block in athlete.skillBlocks where !ids.contains(block.id) { context.delete(block) }
            let existing = Set(athlete.skillBlocks.map(\.id))
            for doc in docs where !existing.contains(doc.id) {
                context.insert(SkillBlock(id: doc.id, sportSlug: doc.sportSlug, skillSlug: doc.skillSlug, targetDate: doc.targetDate,
                                          generatedAt: doc.generatedAt, seed: doc.seed, athlete: athlete))
            }
        case "summary":
            return
        default:
            guard key.hasPrefix("settings."),
                  let settings = try? decoder.decode([String: SettingValue].self, from: json) else { return }
            applySettings(settings, group: String(key.dropFirst("settings.".count)))
        }
    }

    static func applySettings(_ settings: [String: SettingValue], group: String, to defaults: UserDefaults = .standard) {
        if group == "app" { DayStatusBackup.adopt(fromOlderCopy: settings, defaults) }
        let saysDayStatus = settings[DayStatusBackup.marker] != nil
        for key in defaults.dictionaryRepresentation().keys where settingGroup(of: key) == group && settings[key] == nil {
            // A copy from a build that kept the day status elsewhere says nothing about it: a pause after a head injury stays.
            if !saysDayStatus, isDayStatus(key) || key == DayStatusBackup.marker { continue }
            // Dictionaries (practice kinds, push-up sets) aren't in copies from older apps: missing isn't deleted.
            if let value = defaults.object(forKey: key), SettingValue(value) == nil { continue }
            defaults.removeObject(forKey: key)
        }
        for (key, value) in settings where settingGroup(of: key) == group {
            if BackupDictionaries.isPack(key), case .data(let pack) = value {
                for (name, dictionary) in BackupDictionaries.unpack(pack) where settingGroup(of: name) == group { defaults.set(dictionary, forKey: name) }
            } else {
                defaults.set(value.object, forKey: key)
            }
        }
    }

    private static func encode<T: Encodable>(_ value: T) -> Data {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .secondsSince1970
        encoder.outputFormatting = [.sortedKeys]
        return (try? encoder.encode(value)) ?? Data("null".utf8)
    }

    // MARK: - Deleting a backup for real

    private static let pendingDeletesKey = "cloud.pendingDeletes"

    static var pendingDeletes: [String] {
        get { UserDefaults.standard.stringArray(forKey: pendingDeletesKey) ?? [] }
        set { UserDefaults.standard.set(newValue, forKey: pendingDeletesKey) }
    }

    /// Deletes one backed-up document on the server (the row is removed, not
    /// overwritten). Offline or signed out: queued, and done first on the next sync.
    /// Returns whether the server confirmed it.
    @discardableResult
    public static func deleteBackup(_ key: String, apiClient: APIClient = APIClient(baseURL: AppConfig.backendBaseURL),
                                    tokenStore: any TokenStore = KeychainTokenStore()) async -> Bool {
        var meta = loadMeta()
        meta[key] = nil
        saveMeta(meta)
        waitingForKey.remove(key)
        SyncBase.forget(key)
        deletions[key, default: 0] += 1
        if resettable.contains(key) { ResetNumbers.raise(key) }
        var sending = loadMeta(sendingKey)
        sending[key] = nil
        saveMeta(sending, sendingKey)
        if !pendingDeletes.contains(key) { pendingDeletes.append(key) }
        let reset = ResetNumbers.own(key).flatMap { $0 > 0 ? $0 : nil }
        guard !DemoData.isEnabled, let token = try? tokenStore.read(),
              let answer = try? await apiClient.deleteState(key, reset: reset, sessionToken: token) as Int?? else { return false }
        // Another phone is further on, or it was reset again meanwhile: the next sync settles it.
        guard ResetNumbers.own(key) == reset, answer == nil || answer == .some(reset) else { return false }
        pendingDeletes.removeAll { $0 == key }
        return true
    }

    /// The documents a reset empties for good.
    private static let resettable: Set<String> = [campusKey, twinKey]

    /// This phone's copy of a document that was reset elsewhere.
    private static func clear(_ key: String) {
        if key == twinKey { AcademyStore.delete() }
        if key == campusKey { clearCampus() }
        SyncBase.forget(key)
        for name in [metaKey, sendingKey] {
            var notes = loadMeta(name)
            notes[key] = nil
            saveMeta(notes, name)
        }
    }

    private static func clearCampus(_ defaults: UserDefaults = .standard) {
        for key in defaults.dictionaryRepresentation().keys where key.hasPrefix("campus.") { defaults.removeObject(forKey: key) }
    }

    /// Food logging was retired: the old "meals" backup is deleted on the
    /// server once (queued like any other delete, so offline is fine), and
    /// the retired "training starts" time goes from this phone.
    private static let mealsRetiredKey = "cloud.mealsRetired"

    static func retireMealsBackupOnce() {
        let defaults = UserDefaults.standard
        for key in retiredKeys { defaults.removeObject(forKey: key) }
        guard !defaults.bool(forKey: mealsRetiredKey) else { return }
        var meta = loadMeta()
        meta["meals"] = nil
        saveMeta(meta)
        if !pendingDeletes.contains("meals") { pendingDeletes.append("meals") }
        defaults.removeObject(forKey: "trainingStartMinutes")
        defaults.set(true, forKey: mealsRetiredKey)
    }

    static let campusKey = "settings.campus"

    /// "Reset Campus progress" (Project 3, Phase 3.0): every `campus.` value on this phone —
    /// lessons learned, the review queue, where a lesson was left, the counts — and the
    /// backup of them on the server (the row is removed; offline it is queued like any delete).
    /// Campus's interview answers are part of the twin and go with "Delete twin".
    @discardableResult
    public static func resetCampus(defaults: UserDefaults = .standard) async -> Bool {
        clearCampus(defaults)
        return await deleteBackup(campusKey)
    }

    static let twinKey = "settings.academyTwin"
    static let twinMarkerKey = "deleted.academyTwin"
    private static let twinDeletedAtKey = "cloud.twinDeletedAt"

    /// A twin deletion still to be announced to the server (offline).
    static var twinDeletedAt: Date? {
        get { UserDefaults.standard.object(forKey: twinDeletedAtKey) as? Date }
        set { UserDefaults.standard.set(newValue, forKey: twinDeletedAtKey) }
    }

    private static let twinMarkerDoneKey = "cloud.twinMarkerDone"

    /// The newest twin deletion this phone has carried out.
    static var twinMarkerDone: Date? {
        get { UserDefaults.standard.object(forKey: twinMarkerDoneKey) as? Date }
        set { UserDefaults.standard.set(newValue, forKey: twinMarkerDoneKey) }
    }

    /// A twin from before this was deleted on this phone (or by its marker).
    private static var twinGoneSince: Date { max(twinDeletedAt ?? .distantPast, twinMarkerDone ?? .distantPast) }

    /// "Delete twin": the interview, briefings read and performances — on this
    /// phone and in the backup.
    @discardableResult
    public static func deleteTwin() async -> Bool {
        AcademyStore.delete()
        twinDeletedAt = .now
        return await deleteBackup(twinKey)
    }

    /// The deletions still to send. One made offline before a log out is due again now that its account is back.
    private static func deletesWaiting(for athlete: Athlete) -> [String] {
        if let deletedAt = TwinDeletionKept.due(account: athlete.id, kept: TwinDeletionKept.load()) {
            twinDeletedAt = max(twinDeletedAt ?? .distantPast, deletedAt)
            if !pendingDeletes.contains(twinKey) { pendingDeletes.append(twinKey) }
            UserDefaults.standard.removeObject(forKey: TwinDeletionKept.key)
        }
        return pendingDeletes
    }

    // MARK: - Bookkeeping

    struct Meta: Codable, Equatable {
        var hash: String
        var updatedAt: Date
    }

    nonisolated static func digest(_ data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }

    private static func loadMeta(_ name: String = metaKey) -> [String: Meta] {
        guard let data = UserDefaults.standard.data(forKey: name) else { return [:] }
        return (try? JSONDecoder().decode([String: Meta].self, from: data)) ?? [:]
    }

    private static func saveMeta(_ meta: [String: Meta], _ name: String = metaKey) {
        UserDefaults.standard.set(try? JSONEncoder().encode(meta), forKey: name)
    }
}

# Sign-in and backup: states, and a proposal for renewal

For Dominik's screen and Jacob's decision. Built on `task/signin-and-backup`; no screen, nothing live.

## What changed

Until now every failed backup looked like "no connection". The app now keeps why (`BackupHealth`, on the phone only) and can sign
the same athlete in again without emptying the phone (`SignInAgain`).

`CloudSync.status(athlete:)` gives the one answer a screen needs. It compares everything on the phone, so ask when a page opens, not on
every redraw.

| Status | When | What the screen must make clear | Way out |
|---|---|---|---|
| `.noAccount` | guest | nothing is backed up | create an account |
| `.saved(date)` | everything here is on the server | the time | – |
| `.waiting(lastComplete)` | something isn't up yet, or the server left a document out. `nil`: never been complete | that it goes up by itself, and the last complete time. Never "saved" | by itself |
| `.stopped(.offline)` | no connection | nothing is lost | by itself |
| `.stopped(.server)` | the server answered with a fault | not the athlete's fault, nothing is lost | by itself |
| `.stopped(.parentNeeded)` | under 16 in the EU without a yes | everything stays on this phone | the existing "Ask a parent" card |
| `.stopped(.signInExpired)` | 90 days are over, or the sign-in can't be read | **new data is only on this phone** | sign in again |
| `.stopped(.signedOut)` | logged out from another device | the same, and that it was done elsewhere. The athlete may not have done it themselves | sign in again |
| `.stopped(.accountGone)` | the account was deleted | there is no backup any more. What is here stays until the athlete decides | export, or log out |
| `.stopped(.otherAccount)` | the stored sign-in isn't this athlete's | nothing was sent | sign in again |

`problem.needsSignIn` marks the last four. A later "no connection" never hides them; a backup that gets through ends them.

## Signing in again

Get the Apple or Google answer as today, then:

```swift
let outcome = await SignInAgain.finish(athlete: athlete, context: modelContext, apiClient: client) {
    try await client.signInWithApple(identityToken: token, rawNonce: nonce, birthDate: nil, authorizationCode: code)
}
```

**`birthDate` must be nil and `athleteId` must be left out.** The server then only signs in to an account that exists and never creates one.

| Outcome | Meaning |
|---|---|
| `.resumed(saved: true)` | same account, everything that waited is up |
| `.resumed(saved: false)` | same account, the rest goes up by itself |
| `.otherAccount` | someone else's account. Nothing was sent or changed, and that sign-in was ended again. To change accounts: log out first |
| `.noAccount` | no such account: deleted, or another Apple or Google account. None was made |
| `.parentNeeded`, `.offline`, `.failed` | nothing changed; try again |

Rules for the screen: never wipe the phone because a sign-in ended, and never offer "log out" as the way back, because it deletes what
wasn't saved. The Log out page still says "We couldn't reach the server" in this case (`MeSettingsView.AccountProblem.notBackedUp`);
with `status` it can say the real reason.

## Two accounts on one phone

- Every sync, workout, check-in and download first checks that the stored sign-in is this athlete's. If not, nothing is sent.
- A late answer to the old account's request writes nothing into the next account, in either direction. Tested for five kinds of request,
  each answered and refused.

## Tested

With the app's own sync code on Linux (`tools/data-lifecycle/swift/run.sh`) and in `SignInAgainTests` with the real request layer: every state; four workouts,
one of which had arrived before its answer was lost, up exactly once; another account; a deleted account; an account switch during a sync.
**Not tested:** a real phone, the real Apple or Google window, the Keychain after a reinstall.

## Proposal: renew while the app is used

Not built. **The 90 days stay until Jacob decides.** The privacy policy names them, so it would change too.

- New request `POST /auth/renew` with the current sign-in. The server locks the account, looks up the row in `SignIn` and answers with a new token
  for **the same row**, valid for another 90 days.
- Refused: no row (logged out), already expired, a browser sign-in, a parent's yes missing or withdrawn, and sign-ins from before the devices list.
- **A hard end one year after the real sign-in** (`createdAt`, never moved). Then Apple or Google is asked again.
- The app asks at most once a day, after a backup that got through, when fewer than 60 days are left. It keeps the old token until the new one is
  stored, so a lost answer costs nothing.
- Logging a device out ends old and new tokens together, because both name the same row.

| | Today | Proposal |
|---|---|---|
| Someone who trains every week | signs in again every 90 days | once a year |
| Unused phone | ends after 90 days | the same |
| Stolen token, unnoticed | up to 90 days | up to a year, visible in the devices list |

The last line is the price. Showing the devices list in the app should therefore come first. Effort: about one migration-free route, one app call and tests.

## Day status

The kind of day now travels with the sealed private notes, in the `safety` document (Jacob, 2 January 2027).

- The first backup after the update replaces the earlier copy in the general settings, but only once the sealed one can take its place: a phone still waiting for the iCloud Keychain key leaves it alone, and its general settings wait too.
- A head-injury pause in any earlier copy is always taken over, never cleared. A copy from a build that leaves the day status out is no word about it.
- **Order:** this app build first, then the sentence in the privacy policy (`task/day-status-policy`).
- **Two iPhones, one not updated:** the old one no longer finds the day status in the backup and forgets it, **a head-injury pause too**. The updated phone
  keeps it. Update both, and say so in the release notes.
- Like all private notes it now needs iCloud Keychain. Without it, it stays on the phone.

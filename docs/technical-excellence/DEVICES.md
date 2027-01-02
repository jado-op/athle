# Signed-in devices: contract and security check

For whoever builds the Signed-in Devices screen. The screen, its words and where it lives are Dominik's.

**Live on the server** since 2 January 2027 (`2ced55e3`, #45). **App half without a screen**: branch `task/technical-excellence-app`,
`app/Shared/Sources/DevicesAPI.swift`. **Not tried yet:** a real iPhone against the live server.

## Server

| Request | Answer |
|---|---|
| `GET /athlete/devices` | `{ devices: [{ id, kind, device, signedInAt, lastUsedOn, current }], olderSignIns }` |
| `DELETE /athlete/devices/:id` | `204`, also ends that phone's pushes and the browsers it approved. `404` = already gone. |
| `DELETE /athlete/devices/current` | `204`, for Log out. For a sign-in from before the list also `204`, but nothing ends on the server. |
| `POST /athlete/devices/sign-out-others` | `{ signedOut, sessionToken? }`. `sessionToken` only when the caller's own sign-in was from before the list: it replaces the stored one, which has just ended. |

- `kind`: `app` or `dashboard` (a browser; `.browser` in the app). `lastUsedOn` is a day (`2027-01-02`), so never write "active now".
- `olderSignIns: true`: this account has never used "log out all others", so sign-ins from before 2 January 2027 **could** still work. New accounts
  get it too: don't show it as a warning. Such sign-ins can't be listed; only "log out all others" ends them.
  Such a phone isn't in its own list, so no entry is `current`.
- Sign-in accepts `device` (40 characters at most, cleaned). Without it the entry is called "iPhone".
- `401` carries one of: `signed_out` (logged out from another device), `account_gone`, `expired`. Anything else, and no
  connection, does **not** mean logged out.
- A browser session may only log itself out (`403 dashboard_token` otherwise).

## App half (`DevicesAPI.swift`)

| Call | Use |
|---|---|
| `client.signedInDevices(sessionToken:)` | the list |
| `client.signOutDevice(id:sessionToken:)` | one device; "already gone" counts as done |
| `DeviceSessions.signOutOthers(apiClient:tokenStore:)` | all others; stores the replacement token itself, unless someone else signed in meanwhile |
| `DeviceSessions.ended(_:sentWith:tokenStore:)` | `.signedOut`, `.accountGone`, `.expired` or nil. nil also when the error answers an older token than the one stored now |

Already connected on that branch: Log out ends this phone's sign-in (`LocalWipe`), **except with a paired Watch that has the app**:
the Watch uses the same sign-in and first uploads workouts only it has. That entry then stays in the list. Sign-in sends the word "iPhone" or "iPad", and
"log out all others" works while a parent's OK is missing (it sends nothing about the athlete).

## Rules for the screen

1. **Never wipe the phone on `signed_out`.** Workouts that weren't backed up exist only there. Keep them, ask to sign in again;
   the queue then sends them once (tested).
2. **Another account signing in on that phone must not inherit them.** Log out already clears the phone first; an ended session doesn't.
3. Without a connection, say that the other device is **not** logged out yet. Don't remove the row.
4. Two iPhones look alike in the list. Tell them apart by sign-in day and last use. We don't send the phone's own name ("Sam's iPhone").

## Checked

On a throwaway Postgres (`npm run test:db` in `backend/`, 11 device tests) and in Swift on Linux (9 tests):

| Case | Result |
|---|---|
| Log out one device | It, its pushes and its browsers end. The other phone notices nothing. |
| Log out all others | Listed and older sign-ins end, the caller stays in. |
| Current device | Exactly one, the one asking; none for an older sign-in. |
| Expired, revoked, deleted account | Three different words, no data given out. |
| Offline phone logged out, then back | Nothing accepted until it signs in again, then everything once, no duplicates. |
| Logged out in the middle of a sync | Each request wholly stored or wholly refused; "200" always means stored. |
| Account switch on one phone | Pushes move to the new account, data doesn't. The old account's late "stop" can't silence the new one. |
| Browser | Only logs itself out, never outlives the phone that approved it. |
| Account deleted while phones sync | **Was a server error (500), fixed** on `task/backend-reliability`: now `account_gone`, nothing left behind. |
| Private device names | None sent, none stored. |

## Open

- **The Watch has no sign-in of its own.** Giving it one would end the exception above and show it as its own device. Needs app, Watch and server.
- **The app on `master` and on the product branch doesn't react to `signed_out` at all.** It goes on looking signed in while its backup
  quietly fails. This is the most important thing for the screen to solve.
- After Log out without a connection the sign-in stays in the list until it expires or is logged out elsewhere.
- Needs real devices: two iPhones on one account, a lost phone that comes back online, pushes stopping, the Keychain after a reinstall.

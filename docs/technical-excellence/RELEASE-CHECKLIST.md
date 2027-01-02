# Release checklist

Repeat it for every release. It starts nothing: a release is Jacob's decision ([RELEASES](../RELEASES.md)).
**How sure:** V = a machine checks it · S = simulated, not real devices · D = needs real devices or people.

## Before

| # | Check | How | |
|---|---|---|---|
| 1 | One named commit, all four CI jobs green on **it** | `gh run list --commit <sha>`. "Cancelled" isn't green: look whether a Mac was missing or a test failed | V |
| 2 | Server tests | `cd backend && npm test` | V |
| 3 | Sync, devices and deletion on a real database | `cd backend && npm run test:db` (Docker, ~15 s) | V |
| 4 | Corrected bugs stay corrected | `tools/regression-suite.sh` | V |
| 5 | Engine and safety rules | `tools/engine-harness.sh`, the simulation lab | S |
| 6 | Data lifecycle: offline, two phones, restore, deletion | `tools/data-lifecycle/run.sh` | S |
| 7 | Languages complete | `node tools/l10n.mjs status`; native readers are a separate step | V / D |
| 8 | Content builds without differences | `cd content && npm test && npm run build`, then `git status` | V |

## Server first, then the app

| # | Check | How | |
|---|---|---|---|
| 9 | Migration only adds, or is explained | read the SQL; `prisma migrate deploy` on an empty and on a copied layout | V |
| 10 | The **previous** server works on the **new** layout (rollback) | run the old image against it | V |
| 11 | The oldest app build still in use works with the new server | no field removed, no new required field; try one old build | D |
| 12 | Fresh backup, and its restore tried | the weekly restore test; on another machine before launch | V / D |
| 13 | Rollback image kept and its name written down | release record | V |
| 14 | After the deploy: ready, log without errors, sign-in, a save | by hand, ten minutes | D |

## On real devices

| # | Check |
|---|---|
| 15 | Sign in with Apple and Google, log out, sign in again: everything back |
| 16 | Two iPhones, one account: an edit on each, one of them offline; both end the same |
| 17 | Airplane mode: a whole workout, a check-in, then online |
| 18 | Delete the app, install it, sign in: private notes readable again (iCloud Keychain on) and a clear message with it off |
| 19 | Delete account: gone on both phones, can sign up again |
| 20 | Watch: workout with the phone away, later in sync once, not twice. Finish one with the phone away, log out on the phone, then open the Watch: it still reaches the account |
| 21 | Push in the app's language; none after log out |
| 22 | Update over the previous build: nothing lost, no second setup |
| 23 | Pain, head injury and emergency paths, in every language, with VoiceOver and large type |
| 24 | Under 16 in the EU: nothing goes up before the parent's yes; after withdrawing it the account is gone |

## Going back

- **Server:** the previous image. Possible as long as the migration only added something (10).
- **App:** TestFlight can offer the older build; an installed app can't be rolled back. So the server must stay good with both.
- **Data:** a restore loses everything since the last backup. Last resort, and the list of deleted accounts is applied before the server opens.

# Gas Ache? · Roadmap and project tracker

The one place to see what's done, what's next, and what we decided not to do. **Update it whenever you finish or start something** (people and AI assistants alike, see [CLAUDE.md](CLAUDE.md)).

**Live preview (sample data):** https://ma0082201-max.github.io/gas-ache/
**Status:** v1 code complete and tested · not yet on the stores · last updated 2026-12-21

| Area | State |
| --- | --- |
| Android app | Builds (release APK), 47 app tests pass |
| iPhone app | Builds in Xcode (unsigned check) |
| Backend (Firebase) | Code + 85 tests pass · **not deployed yet** |
| Live web preview | Demo mode with sample data |
| Store listings | Text ready in `docs/STORE_LISTING.md` · accounts not created |

---

## 1. Launch checklist (in order)

Owner tasks need your accounts; nobody else can do them. Full steps: [docs/DEPLOY.md](docs/DEPLOY.md).

- [ ] **Owner:** Enable GitHub Pages: repo Settings → Pages → Source: **GitHub Actions**
- [ ] **Owner:** Turn on repo security settings (see [SECURITY.md](SECURITY.md) → "Repository settings")
- [ ] **Owner:** Create Firebase project, Blaze plan + budget alert (DEPLOY Part 1)
- [ ] **Owner:** Deploy rules, functions, privacy page (DEPLOY Part 2)
- [ ] **Owner:** Create admin account (DEPLOY Part 3)
- [ ] **Owner:** Android signing key → GitHub secrets (DEPLOY Part 5)
- [ ] **Owner:** Play Console account, closed test with 12 testers for 14 days (DEPLOY Part 6)
- [ ] **Owner:** Register App Check (Play Integrity + App Attest), then enforce for Firestore
- [ ] Real-device test: report → status → "gas is back" push → widget (needs Firebase)
- [ ] Take store screenshots on a real phone
- [ ] **Owner:** Apple Developer + Codemagic → TestFlight → App Store review (DEPLOY Part 7)
- [ ] AdMob: real ad unit IDs as GitHub variables (DEPLOY Part 4)

## 2. Next up (code)

Ranked by how much they help people in Dhaka per hour of work.

| # | Item | Why it helps | Size |
| --- | --- | --- | --- |
| 1 | Crash reporting (Firebase Crashlytics) | See real-world crashes before users complain | S |
| 2 | Area-level "usually back at" forecast from everyone's reports | Useful even for people who never report | M |
| 3 | Map view (OpenStreetMap, no paid key) | Faster to scan your neighbourhood | M |
| 4 | Water supply status (WASA) | Same problem, same users | M |
| 5 | Waterlogged-roads reports in monsoon | Seasonal, high demand | M |
| 6 | iPhone home-screen widget (WidgetKit) | Parity with Android | M, needs a Mac |
| 7 | Migrate to `package:material_ui` (Flutter 3.50 deprecation) | Future-proof; today only hints | S |
| 8 | Power BI / BigQuery dashboard of supply by area | Public data story, portfolio | M |
| 9 | Remove-ads subscription | Revenue that doesn't depend on ads | S |

## 3. Ideas parked (maybe later)

- Per-area alert switches (today the switches apply to all followed areas)
- Quiet hours (needs data-only pushes; phone Do Not Disturb works meanwhile)
- Automatic notice import from Titas/DESCO/DPDC websites (only with their permission; hand-typed for now)
- More cities (Chattogram, Gazipur) once Dhaka has enough reporters

## 4. Not doing (and why)

| Idea | Why not |
| --- | --- |
| Automatic power-cut detection from the charger | Android blocks it in the background; Play rejects always-on services; Wi-Fi dies with the power anyway |
| Scraping Facebook notices | Against Facebook's terms; notices are typed by hand with a source link |
| Free-text posts or chat | Needs moderation and brings abuse; taps only |
| Collecting location, name or phone number | Not needed; keeps users safe and store forms simple |
| Paid Google Maps | Needs a billing key; the grid board works without it |

## 5. Known limits and tech debt

- **Fake confirmations:** one person reinstalling on several phones could fake 3 confirmations in one area. Mitigated by rate limits, App Check and the 45-minute window. If abused, raise `CONFIRM_THRESHOLD`.
- **Sample data:** the live preview and any build without Firebase run on generated data and say so on screen.
- **Status ageing:** an area's status is recalculated when someone reports; the app hides anything older than 2 hours.
- **Tests vs real services:** push delivery, App Check and the widget's background report can only be verified on real devices with the Firebase project.

## 6. Decisions log

| Date | Decision |
| --- | --- |
| 2026-11-30 | Idea chosen after a Claude–Gemini debate: crowdsourced gas/power status for Dhaka |
| 2026-11-30 | Android first; local sponsor cards first, AdMob rewarded ads second |
| 2026-12-01 | Phone can only read the database; all writes go through Cloud Functions with App Check |
| 2026-12-01 | Grid "Dhaka board" instead of a map (no paid API key) |
| 2026-12-01 | iOS uses Swift Package Manager only (Flutter 3.50) |
| 2026-12-21 | Moved to github.com/ma0082201-max/gas-ache; added demo mode and live web preview |
| 2026-12-21 | Public repo hardening: pinned Actions, least-privilege CI, CodeQL, Dependabot |

## 7. How to update this file

- Tick a checkbox or move a row when work is done; add the date to the decisions log for anything that changes direction.
- Add new ideas to section 3 first; promote to section 2 with a "why it helps" line.
- Keep the status table at the top true. If a check fails in CI, say so here until it's fixed.

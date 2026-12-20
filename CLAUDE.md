# Notes for AI assistants (Claude Code, Claude in VS Code) and contributors

Read this before changing anything. Track progress in [ROADMAP.md](ROADMAP.md): tick items when done, add new ones, log decisions.

## What this is

Gas Ache? (গ্যাস আছে?): Dhaka residents tap On/Low/Off for gas and power; 3+ neighbours confirm a state; followers get a push when gas returns. Flutter app (Android, iOS, web demo) + Firebase backend. Bangla is the default language.

## Commands

```bash
# App (from app/)
flutter pub get
flutter analyze --no-fatal-infos
flutter test
flutter run -d chrome --dart-define=DEMO=true   # sample data, no Firebase needed
flutter run                                     # phone; demo mode too until Firebase is configured

# Backend (from firebase/functions/)
npm ci && npm test && npm run build

# Security rules tests (from firebase/rules-tests/, needs Java 21)
npm ci && npm run test:emulator

# After changing native setup or icons (from app/)
python tool/make_icons.py
python tool/prepare_platforms.py
```

CI (`.github/workflows/ci.yml`) runs all of this on every push and publishes the web preview. Logs land on branches `ci-logs-app`, `ci-logs-backend`, `ci-logs-ios`.

## Map of the code

| Path | What |
| --- | --- |
| `app/lib/core/` | theme (`theme.dart`), all text in both languages (`strings.dart`), formatting, config |
| `app/lib/data/` | models, Firestore/Functions/FCM/ads services, pure logic (`diary_logic`, `history_logic`, `topics`), `demo_backend.dart` |
| `app/lib/state/providers.dart` | Riverpod wiring; demo vs Firebase chosen here |
| `app/lib/ui/` | screens, one folder each |
| `app/tool/` | `prepare_platforms.py` (native setup), native widget sources, icon generator |
| `firebase/functions/src/` | `status.ts` (rules for confirming), `validation.ts`, `messages.ts`, `index.ts` (callables) |
| `firebase/firestore.rules` | read-only rules for the app |
| `shared/areas.json` | the single list of areas (copied to `app/assets/`) |

## Rules that must not be broken

1. **The app never writes to Firestore.** Every write is a Cloud Function with `enforceAppCheck: true`, auth required, strict input validation. Don't loosen `firestore.rules`; add a callable instead.
2. **Validate everything on the server.** Unknown fields are rejected. Area IDs must exist in `shared/areas.json`.
3. **Keep twins in sync:** `shared/areas.json` = `app/assets/areas.json` (a test checks); `CONFIRM_THRESHOLD`/`REPORT_COOLDOWN_MS` in `status.ts` = `AppConfig` in `config.dart`; topic names in `messages.ts` = `topics.dart`.
4. **Every user-facing string goes in `strings.dart` in both Bangla and English.** Check long Bangla text at 130% text size; the walkthrough tests do this.
5. **No secrets in the repo.** Keystores, `key.properties`, service-account JSON and `.p8` files are git-ignored; CI reads them from GitHub secrets. Firebase client config (`firebase_options.dart`, `google-services.json`) is not secret.
6. **Links:** open only `https`, `mailto`, `tel` (`openLink` in `common_widgets.dart`). Validate URLs again on the phone.
7. **No personal data:** no location permission, no name/phone, diary stays on the phone. Update the privacy policy (`firebase/public/privacy.html`) and `docs/STORE_LISTING.md` data-safety answers if that ever changes.
8. **Sample data must say it's sample data.** Demo notices have no source links and are labelled "Sample".
9. **CI actions are pinned to commit SHAs.** When updating, pin the new SHA with the version as a comment.

## How to make a change

1. Write or update a test first when logic changes (`app/test/`, `firebase/functions/test/`, `firebase/rules-tests/`).
2. Keep pure logic out of widgets so it can be unit-tested.
3. Run analyze and tests locally (or push and read `ci-logs-app`).
4. Update `ROADMAP.md` and, if user-visible, `docs/STORE_LISTING.md`.
5. Bump `version:` in `app/pubspec.yaml` before a store release (the number after `+` must always increase).

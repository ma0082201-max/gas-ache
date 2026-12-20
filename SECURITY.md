# Security policy

## Reporting a vulnerability

Please **don't open a public issue** for security problems. Use GitHub's private report instead: this repo → **Security** tab → **Report a vulnerability**. You'll get a reply within 7 days. Please give us a reasonable time to fix it before telling anyone else.

In scope: the Flutter app, the Cloud Functions, the Firestore rules, the CI workflows and the hosted privacy page. Out of scope: Google/Firebase/Apple services themselves, and the demo web preview's sample data.

## How the app is protected

| Threat | Protection |
| --- | --- |
| Someone writes fake data straight to the database | Firestore rules deny every write from apps; only Cloud Functions write (`firebase/firestore.rules`, tested in `firebase/rules-tests`) |
| Scripts or modified apps call the backend | Every Cloud Function requires App Check (Play Integrity / App Attest) plus a signed-in user |
| One person spams reports | One report per person per utility every 10 minutes, enforced in a server transaction; each person counts once |
| Malformed or malicious input | Strict validation: fixed list of areas, states and providers; unknown fields rejected; text length and control/bidi characters checked; https-only links |
| Admin impersonation | Admin actions check the `admin` custom claim on the server; the hidden screen is only a convenience |
| Bulk scraping | Reads require sign-in; list queries are capped (100 / 50 / 48 docs) |
| Harmful links in notices or sponsor cards | The app opens only `https`, `mailto` and `tel` and re-validates on the phone |
| Other apps triggering widget reports | The widget's background receiver isn't exported; only known URIs are accepted |
| Leaking personal data | No location, name or phone collected; anonymous IDs; reports auto-delete after 90 days (TTL); backups disabled |
| Supply-chain attacks via CI | Actions pinned to commit SHAs, least-privilege tokens, secrets never exposed to pull requests from forks, Dependabot + CodeQL |
| Leaked signing keys | Keystores and `key.properties` are git-ignored, read from GitHub secrets, deleted from the runner after the build |

Known limitation: one person could reinstall the app on several devices to fake confirmations in a single area. See ROADMAP.md → "Known limits".

## Repository settings (owner: turn these on once)

GitHub → this repo → **Settings**:

- [ ] **Code security** → enable **Private vulnerability reporting**
- [ ] **Code security** → enable **Dependabot alerts** and **Dependabot security updates**
- [ ] **Code security** → **Secret scanning** and **Push protection** (blocks pushes containing keys)
- [ ] **Branches** → add a rule for `main`: require a pull request and the **CI** checks to pass before merging
- [ ] **Actions → General** → "Workflow permissions": **Read repository contents** (the workflows ask for more only where needed); untick "Allow GitHub Actions to create and approve pull requests"
- [ ] **Pages** → Source: **GitHub Actions**

And in Firebase (after launch): App Check → **Enforce** for Cloud Firestore and Authentication; set a billing budget alert.

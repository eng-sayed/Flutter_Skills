# Phase 8: checks and report

Two apps: once for each.

## Checks

```bash
dart run build_runner build
dart format lib test tool
flutter analyze
flutter test --coverage
bash tool/coverage_gate.sh 80
bash tool/structure_audit.sh
dart run tool/rules_audit.dart
dart run tool/secrets_audit.dart
flutter build apk --debug --flavor dev --dart-define-from-file=env/dev.env
flutter build ios --simulator --debug --flavor dev --dart-define-from-file=env/dev.env
```

`secrets_audit` and its test need git. Without it, report them as not run, and tell the user to run them after `git init` and **before the first commit**.

By eye:

- [ ] The template's name is nowhere: the `grep` of phase 2 prints nothing
- [ ] `API_BASE_URL` is set in the three `env/*.env` files, or in the report
- [ ] Splash goes to login without a session and to home with one
- [ ] Logout and a refused token both end on login, and the next user sees nothing of the last one
- [ ] Every feature in `_schedule.md` is done, or its blocked part is in the report
- [ ] `lib/features/tickets` removed by the steps in `docs/PROJECT_SETUP.md`, or kept because the user wants it
- [ ] The app opened on a simulator, in Arabic and in English

## Report

The folder, the package, both store ids, the features, the result of each check, what is blocked, and what was **not verified** and why (no device, no backend, no Firebase). Then only the lines below that still apply.

**Before the stores**

- App icon and native splash, from the logo.
- Android upload key and `android/key.properties` ([scaffold.md](scaffold.md) 2.1). A release without it fails.
- `ios/Runner/PrivacyInfo.xcprivacy`: the data the app collects.
- `ErrorReporter.sink` in `main.dart`: until it is set, nobody hears about a crash.
- In-app account deletion, required by Apple and Google when the app has accounts.
- Sign in with Apple, if there is another social login on iOS.

**Keys**

- `env/*.env` are not in git: keep them in the team's password manager.
- `TLS_PINS` only for money or medical data, and only after reading its section in `docs/PROJECT_SETUP.md`.

**Notifications**

- The APNs key in the Firebase console, and the Push capability in Xcode.
- The Firebase files are not in git. CI and every new clone need them, or the build fails.
- The backend sends data-only messages.

**Links and payment**

- `deep-linking`, if the payment provider or a shared link opens the app.
- The return addresses of the gateway, confirmed with the backend.

**CI**

- `.github/workflows/ci.yml` came with the copy. It works after the app is on GitHub.

## Resume

| Later the user sends | Do |
|---|---|
| A Firebase project | [infrastructure.md](infrastructure.md) 4.8 |
| Postman | `api-pipeline` for each UI preview feature, then its tests |
| The contract of chat or calls | `chat-feature` or `calls-feature`, from the blocked items |
| "Add payment", static pages, or choosing a place | [infrastructure.md](infrastructure.md) 4.3, 4.4, or 4.6, with `template/` from `<base>` and its imports changed to the app's package |
| A link that opens the app | `deep-linking` |

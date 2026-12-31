# Phases 0–3: copy, rename, look

Two apps: run this once for each, see [dual-app.md](dual-app.md).

## 0 Pre-flight

In `<base>`:

```bash
cat .fvmrc
flutter --version
git status --porcelain
git log --oneline -1
grep '^name: mason_flutter_base' pubspec.yaml
ls tool/rename_project.dart env/dev.env.example .agents/skills/build-new-app/template
```

- The `flutter` on the PATH may be an old one. Use the SDK that `.fvmrc` names (`fvm flutter`, or its full path) for **every** `flutter` and `dart` command here.
- `git status` prints anything: stop and tell the user. Do not stash or discard.
- One of the last two commands fails: this is an old branch or not the template. Stop and say which branch is checked out.
- `<apps>/<project_name>` exists: stop.

## 1 Copy

Only files that git tracks. A plain folder copy would also take the template's filled `env/*.env`, signing files, and build output.

```bash
mkdir "<apps>/<project_name>"
git ls-files -z | rsync -a --from0 --files-from=- ./ "<apps>/<project_name>/"
```

Check that the copy has `lib/`, `AGENTS.md`, `.agents/`, and the link `.claude/skills`, and has no `.git`.

Then move the session to the new folder (in Cursor `move_agent_to_root`; in other tools open the folder, or use full paths). Everything below runs there.

If the user agreed to drop desktop and web: `rm -rf macos web`.

## 2 Rename

```bash
dart run tool/rename_project.dart --name <pkg> --org <org> \
  --display "<name under the icon>" --display-ar "<Arabic name>"
```

Use `--id <full id>` in place of `--org` when the user gave the whole id. The script prints both store ids; `dev` and `staging` add `.dev` and `.staging`. Keep them for Firebase.

It changes the package name and imports, the ids, the name under the icon, the title in `lib/app.dart`, `app_name` and `splash_title` in both languages, the names in `.vscode/launch.json`, and creates `env/<flavor>.env`.

`--display` is also the English name. If the name under the icon is Arabic, set `app_name` and `splash_title` in `en.json` after it.

By hand: `API_BASE_URL` in `env/dev.env`, `env/staging.env`, and `env/prod.env`, with `/` at the end. No address goes in the code.

```bash
grep -rnE 'mason_flutter_base|masonFlutterBase|Mason Flutter Base' lib test integration_test android ios assets .vscode |
  grep -v '^test/tool/'
```

It must print nothing.

### 2.1 Android upload key, if the user has one

Without it only release builds fail, so it can wait. Do not create one, and do not print or read out what is in the files.

1. Copy the key file to `android/app/key.jks` and the properties file to `android/key.properties`.
2. `storeFile` in it is relative to `android/app`: `storeFile=key.jks`. Change that line only, with `sed`.
3. `git check-ignore`, or `android/.gitignore` when there is no git yet, must cover both files.

One key shared by several apps is fine for test builds. Each app that goes to Google Play gets its own.

## 3 Look

**Font.** Keeping Cairo: skip. Otherwise put the files in `assets/fonts/`, replace the `fonts:` block in `pubspec.yaml`, set `AppTextStyles.fontFamily`, and change the file and family in `loadAppFont` in `test/support/localized_app.dart`. Then remove `Cairo-Variable.ttf`. Details: `theming-fonts`.

**Colors.** Change the values in `lib/core/theme/app_colors.dart`, not the names: shared widgets use them. `primary` also makes the Material color scheme. No dark palette: pick a `scaffoldDark` that fits and say so. No names for one screen (`homeHeader`). Details: `design-tokens`.

**Icons and pictures.** SVG in `assets/icons/`, pictures in `assets/images/`. Their paths are constants in one registry under `lib/core/theme/`, shown with `AppSvgIcon` and `AppCachedImage`. The registry's name goes in the app overlay (phase 4).

**Translations.** `ar.json` and `en.json` always have the same keys. Keep the ones the template has: shared widgets use them.

```bash
flutter pub get
dart run build_runner build
flutter analyze
flutter test --update-goldens test/golden
flutter test
```

`--update-goldens` because the colors or the font changed. On macOS only, and look at the pictures in `test/golden/images` before going on: unreadable text on the new color shows there.

Without git one test fails, `git does not take the filled env files`. That is expected; any other failure is not.

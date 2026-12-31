# Flutter_Skills — icraft

Agent Skills for iCraft Flutter work. Same `SKILL.md` format on **Cursor**, **Claude Code**, and **Codex**.

Branch: **`icraft`**

## Skills on this branch

| Skill | Trigger | What it does |
|-------|---------|----------------|
| `storeshots` | `/storeshots` · سكرينات الاستور | App Store + Play screenshots, Feature Graphic, 512 icon, listing copy |
| `prod` | `/prod` · release | iOS archive then (on request) Android appbundle |
| `store-review` | `/store-review` · التطبيق اترفض | Check the app against App Store and Google Play policy, draft App Privacy, Data safety and reviewer notes, handle a rejection |
| `qa-flow` | `/qa-flow` · اختبر التطبيق | Walk the main flows on a simulator or device in every language and theme, break the network of the running app on purpose, report with screenshots |
| `api-sync` | `/api-sync` · قارن الـ API | Postman or OpenAPI against the Dart code: missing endpoints, unsent and unread fields, fields that can be null, then the update |
| `notifications-doctor` | `/notifications-doctor` · الإشعارات مش بتوصل | Check handlers, channel, icon, iOS capability, Firebase files and payload, then test every app state |
| `crash-fix` | `/crash-fix` · التطبيق بيكراش | Read a stack trace (obfuscated too), find the cause, write a failing test, fix it |
| `perf-size` | `/perf-size` · حجم التطبيق كبير | Large, repeated and unused assets, builds compared, start time, jank and memory |
| `build_test` | `/build_test` · ارفع تيست | Android APK → Firebase App Distribution (`testers`) |
| `build-new-app` | `/build-new-app` · اعمل اب جديد | Scaffold from `flutter_clean_arch_base` |
| `clone` | `/clone` · كلون | Clone from iCraft GitLab + unified keystore |
| `codex-plan` | `/codex-plan` · `cp:` | Codex plans (read-only), Cursor executes |
| `flutter-migration` | `/flutter-migration` · مايجريشن | Upgrade to the latest stable Flutter, prepare for iOS 27 (UIScene), fix Gradle/Xcode/pub breakage, build and check |
| `redesign-app` | `/redesign-app` · جدد التصميم | Redesign every screen without changing the logic: design layer or Liquid Glass, dark mode, previews with fake data, comparison with the original, video |

Canonical files live in **`.agents/skills/`** (Codex + Cursor).  
`.claude/skills/`, `.cursor/skills/`, and `.codex/skills/` are **symlinks** to the same folders so opening this repo in any of those tools loads the skills.

## Install (every machine)

```bash
git clone -b icraft https://github.com/eng-sayed/Flutter_Skills.git
cd Flutter_Skills
./install.sh
```

`install.sh` symlinks the skills into:

| Tool | User (all projects) | Project (this repo) |
|------|---------------------|---------------------|
| Cursor | `~/.cursor/skills/` and `~/.agents/skills/` | `.cursor/skills/` · `.agents/skills/` |
| Claude Code | `~/.claude/skills/` | `.claude/skills/` |
| Codex | `~/.agents/skills/` · `~/.codex/skills/` | `.agents/skills/` · `.codex/skills/` |

**Any other AI agent** with a terminal: tell it `Read ~/.agents/skills/flutter-migration/SKILL.md in full and follow it` (same for any other skill).

Restart the app/CLI after install. Then invoke `/prod`, `/store-review`, `/qa-flow`, `/api-sync`, `/notifications-doctor`, `/crash-fix`, `/perf-size`, `/build_test`, `/build-new-app`, `/clone`, `/codex-plan`, `/flutter-migration`, `/redesign-app`, or `/storeshots`.

`storeshots` also needs Python once: `install.sh` runs its `setup.sh` (`pillow` + Playwright Chromium).

## Layout

```
.agents/skills/          ← source of truth
  storeshots/            ← includes tool/ HTML + fonts + scripts
  prod/
  store-review/          ← policy scanner + Apple, Google, data form and rejection references
  qa-flow/               ← project scan, network breaker, device states
  api-sync/              ← Postman / OpenAPI comparison
  notifications-doctor/  ← project scan, simulator push, payload reference
  crash-fix/             ← stack trace reader
  perf-size/             ← size report and build comparison
  build_test/
  build-new-app/         ← + flutter-migration.md, review-and-motion.md, templates/ (motion kit, screenshot + flow tests)
  clone/
  codex-plan/
  flutter-migration/     ← scripts + full migration brief
  redesign-app/          ← references + preview, comparison and film scripts + Liquid Glass templates
.claude/skills/ → symlink
.cursor/skills/ → symlink
.codex/skills/  → symlink
install.sh
```

## Notes

- `redesign-app` needs `ffmpeg` for contact sheets and videos.
- `install.sh` replaces old links. A real folder with the same name is moved to `~/.skills-backup`, never deleted.
- `.claude/skills` and the global links follow the branch that is checked out here: after switching branch, run `./install.sh` again.
- Paths use `$HOME/Desktop/projects` and `$HOME/Downloads` — not a specific username.
- `storeshots`: copy the **whole folder** (`tool/` is required). Do not send `SKILL.md` alone.
- `build-new-app` expects the base repo at `$HOME/Desktop/projects/flutter_clean_arch_base`. It migrates the copy to the newest Flutter stable (verified 3.50.2) — see `flutter-migration.md`.
- `clone` fetches from `git.aait.cloud/icraftsa/flutter/sayed-ashraf/`.

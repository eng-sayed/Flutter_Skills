# Flutter_Skills — icraft

Agent Skills for iCraft Flutter work. Same `SKILL.md` format on **Cursor**, **Claude Code**, and **Codex**.

Branch: **`icraft`**

## Skills on this branch

| Skill | Trigger | What it does |
|-------|---------|----------------|
| `storeshots` | `/storeshots` · سكرينات الاستور | App Store + Play screenshots, Feature Graphic, 512 icon, listing copy |
| `prod` | `/prod` · release | iOS archive then (on request) Android appbundle |
| `build_test` | `/build_test` · ارفع تيست | Android APK → Firebase App Distribution (`testers`) |
| `build-new-app` | `/build-new-app` · اعمل اب جديد | Scaffold from `flutter_clean_arch_base` |
| `clone` | `/clone` · كلون | Clone from iCraft GitLab + unified keystore |
| `codex-plan` | `/codex-plan` · `cp:` | Codex plans (read-only), Cursor executes |
| `flutter-migration` | `/flutter-migration` · مايجريشن | Upgrade to the latest stable Flutter, prepare for iOS 27 (UIScene), fix Gradle/Xcode/pub breakage, build and check |

Canonical files live in **`.agents/skills/`** (Codex + Cursor).  
`.claude/skills/`, `.cursor/skills/`, and `.codex/skills/` are **symlinks** to the same folders so opening this repo in any of those tools loads the skills.

## Install (every machine)

```bash
git clone -b icraft https://github.com/eng-sayed/Flutter_Skills.git
cd Flutter_Skills
./install.sh
```

`install.sh` symlinks the four skills into:

| Tool | User (all projects) | Project (this repo) |
|------|---------------------|---------------------|
| Cursor | `~/.cursor/skills/` and `~/.agents/skills/` | `.cursor/skills/` · `.agents/skills/` |
| Claude Code | `~/.claude/skills/` | `.claude/skills/` |
| Codex | `~/.agents/skills/` · `~/.codex/skills/` | `.agents/skills/` · `.codex/skills/` |

**Any other AI agent** with a terminal: tell it `Read ~/.agents/skills/flutter-migration/SKILL.md in full and follow it` (same for any other skill).

Restart the app/CLI after install. Then invoke `/prod`, `/build_test`, `/build-new-app`, `/clone`, `/codex-plan`, or `/storeshots`.

`storeshots` also needs Python once: `install.sh` runs its `setup.sh` (`pillow` + Playwright Chromium).

## Layout

```
.agents/skills/          ← source of truth
  storeshots/            ← includes tool/ HTML + fonts + scripts
  prod/
  build_test/
  build-new-app/         ← + flutter-migration.md, review-and-motion.md, templates/ (motion kit, screenshot + flow tests)
  clone/
  codex-plan/
  flutter-migration/     ← scripts + full migration brief
.claude/skills/ → symlink
.cursor/skills/ → symlink
.codex/skills/  → symlink
install.sh
```

## Notes

- Paths use `$HOME/Desktop/projects` and `$HOME/Downloads` — not a specific username.
- `storeshots`: copy the **whole folder** (`tool/` is required). Do not send `SKILL.md` alone.
- `build-new-app` expects the base repo at `$HOME/Desktop/projects/flutter_clean_arch_base`. It migrates the copy to the newest Flutter stable (verified 3.50.2) — see `flutter-migration.md`.
- `clone` fetches from `git.aait.cloud/icraftsa/flutter/sayed-ashraf/`.

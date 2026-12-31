# Flutter_Skills

Canonical Agent Skills: `.agents/skills/`.

Global install on this machine: `./install.sh` (Cursor + Claude Code + Codex).

If your tool does not load skills by itself: when a request matches a row below, read `.agents/skills/<skill>/SKILL.md` in full and follow it. Paths inside a skill are relative to its folder.

| Skill | Use when |
|-------|----------|
| storeshots | Store listing screenshots, feature graphic, keywords |
| prod | Production iOS archive / Android appbundle |
| store-review | Policy review before submission, App Privacy / Data safety drafts, store rejections |
| qa-flow | Test the running app like a user: flows, languages, dark mode, no network, errors, empty lists |
| api-sync | Compare Postman / OpenAPI with the app, then update endpoints and models |
| notifications-doctor | Push notifications that do not arrive, show twice or open the wrong screen |
| crash-fix | Crash report or stack trace to cause, fix and test |
| perf-size | App size, start time, jank and memory, measured before and after |
| build_test | Test APK to Firebase testers |
| codex-plan | Codex plans read-only, then Cursor executes |
| flutter-migration | Upgrade a project to the latest stable Flutter (Android + iOS), iOS 27 / Xcode 27 readiness |
| redesign-app | Redesign an existing app's screens with its logic unchanged, Liquid Glass, dark mode, video of the screens |
| build-new-app | Build a new app, or two, from Mason Flutter Base |

## Editing this repo

- `main` is for any Flutter project. `icraft` adds `clone` and `redesign-app/references/icraft.md`, and has its own `build-new-app` for another base: do not copy one over the other. Everything else is the same on both: change it on both.
- The repo is public: no client names beyond what `clone` needs, no phone numbers, tokens, passwords or server addresses.
- A new skill needs its folder in `.agents/skills/`, a link in `.claude/skills`, `.cursor/skills` and `.codex/skills`, and a row here, in `CLAUDE.md` and in `README.md`.
- `build-new-app` on `main` is a copy of `.agents/skills/build-new-app` in Mason Flutter Base. Change it there, run that repo's checks, then copy the folder here.
- Write a lesson only after it happened in a project, with its cause and the fix. Run a script on a real project before committing it.

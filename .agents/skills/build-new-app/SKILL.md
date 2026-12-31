---
name: build-new-app
description: >-
  Build a new Flutter app from Mason Flutter Base: copy it without .git, rename it,
  apply fonts, colors, and icons, set up the session, payment page, static
  pages, and Firebase, then split a Figma file into features and build them.
  Also builds two separate apps when the user gives two project names separated
  by "," or "،" (for example a user app and a provider app). Use when the user
  says "build-new-app", "استخدم build-new-app", "اعمل اب جديد", "سكافولد مشروع",
  "تطبيقين", "يوزر و بروفايدر", or gives a project name plus a full Figma URL to
  start a new app.
---

# build-new-app

`<base>` is the template, Mason Flutter Base: the open repo when the name in its `pubspec.yaml` is `mason_flutter_base`, otherwise the user's clone of it. Look for that name in the `pubspec.yaml` files of the folders where the user keeps projects; ask for the path when there is none or more than one. `<apps>` is the folder that holds `<base>`. The new app is `<apps>/<project_name>`.

This skill can also be installed outside `<base>`. The copy in `<base>/.agents/skills/build-new-app` is tested with that code: when it differs from this one (`diff -rq`), follow the one in `<base>` and tell the user that this one is old.

This file is the order of work. Rules of the code are in `AGENTS.md`, the contract, and the other skills. They are not repeated here; when they disagree with this file, they win.

## Hard rules

1. **Never edit `<base>`**, its rules, or its pubspec. Never copy an app that was made from it: only `<base>`.
2. After the copy, work only in the new app, with its own `AGENTS.md` and `.agents/`.
3. No `git init` and no commit in the new app unless the user asks.
4. A required input is missing: ask. Do not invent app ids, colors, Firebase files, payment addresses, or socket events.
5. Phase 4 comes before every Figma screen.
6. Take only what the app needs. An app without payment, chat, calls, or a map gets no package, permission, or code for them.
7. Never `pod install`: iOS uses Swift Package Manager.

## Triggers

| The user sends | Do |
|---|---|
| `build-new-app`, `اعمل اب جديد`, `سكافولد مشروع` | Everything, from phase 0 |
| `name1, name2` or `name1، name2` | Two apps: read [dual-app.md](dual-app.md) before phase 0 |
| A project name and a Figma URL | Everything; ask only for what is missing |
| Something later: Firebase, Postman, a chat contract | "Resume" in [checklist.md](checklist.md) |

## Files

| Phase | File |
|---|---|
| Two names only | [dual-app.md](dual-app.md) |
| 1–3 Copy, rename, look | [scaffold.md](scaffold.md) |
| 4 Infrastructure and rules | [infrastructure.md](infrastructure.md), ready code in `template/` |
| 5–7 Splash and features | [figma-features.md](figma-features.md) |
| 8 Checks and what is left for the user | [checklist.md](checklist.md) |

Read them from `<base>`: phase 4 removes this skill from the new app.

```
Progress:
- [ ] 0 Inputs and pre-flight
- [ ] 1 Copy
- [ ] 2 Rename
- [ ] 3 Fonts, colors, icons
- [ ] 4 Infrastructure + rules of the new app
- [ ] 5 Splash
- [ ] 6 Figma → features + task files
- [ ] 7 Build the features
- [ ] 8 Checks + report
```

## Phase 0 — Inputs

Ask once for everything that is missing, before touching any file.

| Input | Required | Notes |
|---|---|---|
| Project name | yes | Folder and Dart package, `snake_case` |
| Display name, Arabic and English | yes | One of them goes under the icon: ask which |
| Store id | yes | `--org com.company` gives `com.company.my_app` on Android and `com.company.myApp` on iOS, because iOS takes no underscores. `--id com.company.app` is the same id on both |
| Figma URL | yes | Whole file, Arabic RTL |
| Splash URL | yes | Its own node |
| Colors | yes | Mapped into `AppColors` |
| Font files | if not Cairo | `.ttf` or `.otf`, with the weights |
| API address | ask | One for each of dev, staging, prod. Missing ones stay as the example and go in the report |
| Payment, chat, calls, map? | ask, if Figma does not show it | Decides what phase 4 adds |
| Google Maps key | when there is a map | Goes in `env/<flavor>.env`, never in the chat or the code |
| Android upload key | optional | A path on the user's machine. See 2.1 in [scaffold.md](scaffold.md) |
| Postman collection | optional | Without it: `api-design`, or UI only |
| Firebase project | optional | Can come later |
| Icons | optional | Missing ones are exported from Figma |
| Delete `macos/` and `web/`? | ask | Default yes |

Then the pre-flight in [scaffold.md](scaffold.md).

## Example

> build-new-app
> المشروع `qatra`، والـ id `com.qatra.app`
> فيجما: https://www.figma.com/design/xxx/App?node-id=0-1
> سبلاش: https://www.figma.com/design/xxx/App?node-id=12-40
> الألوان في المرفقات، وPostman هبعته

Ask for the display names, the API addresses, and what else is missing → phases 1–4 (Firebase waits for its project) → splash → show the feature list → build the features → checks and report.

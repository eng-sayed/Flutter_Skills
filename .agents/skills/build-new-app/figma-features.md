# Phases 5–7: splash and features

The design is Arabic, right to left. How to read Figma is in `figma-to-flutter` and `figma-mcp-mapping`; if a tool-specific Figma skill is installed, load it before its calls. Figma does not answer: stop and say so, do not guess the design.

Two apps: each has its own Figma file and splash.

## 5 Splash

1. Read the splash node and its screenshot.
2. Build it in `lib/features/splash`, one widget per file. The status bar comes from `AnnotatedRegion` with `Helpers.overlayStyle` (`scaffold-patterns`).
3. Add the login and home routes with placeholder screens: the name in `AppRoutes`, the same name in `AppRoutes.registered` (without it the navigation is ignored), and the screen in `AppRouter.screenFor`.
4. Leave the splash when its time or animation ends. `UserCubit` is ready before the first frame:

```dart
final next = getIt<UserCubit>().isLoggedIn ? AppRoutes.home : AppRoutes.login;
unawaited(AppNavigator.offAllNamed(next));
```

   A timer that is still running when the screen closes must be cancelled in `dispose`.
5. Update `test/app_flow_test.dart` and `test/widget_test.dart`, which expect a splash that stays.

## 6 From Figma to features

### 6.1 Find the screens

By `figma-task-extractor`, phase 1 and its filtering rules. States of one screen (error, empty, loading) are one screen.

### 6.2 Group them

One folder for a feature, not for a frame:

| Feature | Screens |
|---|---|
| `auth` | Login, register, code, forgot, reset, activation (`NeedActiveFailure`) |
| `onboarding` | Intro, guest |
| `home` | Tab shell and home tab |
| `profile` | Profile, edit, settings, language, delete account, logout |
| `notifications` | The folder is there: extend it |
| `payment` | Checkout |
| From the product | Orders, products, … |

Privacy, terms, and about are not a feature: they are `StaticPageScreen` with an endpoint.

Three kinds have their own skill, with a list of requirements and a check that must pass. Use it, do not build them as normal screens:

| In Figma | Skill | Check |
|---|---|---|
| Chat, conversations | `chat-feature` | `dart run tool/feature_proof.dart chat` |
| Voice or video calls | `calls-feature` | `dart run tool/feature_proof.dart calls` |
| Items on a map | `map-feature` | `dart run tool/feature_proof.dart map` |

One place chosen on a map ("حدد الموقع") is not `map-feature`: it is 4.6 in [infrastructure.md](infrastructure.md).

Without the backend's contract they are built behind their interfaces, and what depends on it is written as blocked.

### 6.3 Task files

In the new app: `.agents/prompts/tasks/_schedule.md` (feature, screens, API, status) and one `.agents/prompts/tasks/<feature>.md` from `.agents/prompts/feature_prompt.md`, with every frame's name and URL, its endpoints, and the mode: UI preview, or UI + API.

**Show the user the grouping and the plan, and wait for the yes.** It replaces the approval that `feature-prompt` asks for each feature. Something outside it needs a new question.

## 7 Build

Order: `auth`, then the `home` shell, then the rest. In each one: `feature-development`, the shape of `lib/features/tickets`, and tests for its data, cubits, and flow.

### In parallel

Only features that do not need each other, **three at most**. Without subagents, build them one after another in the same way.

Shared files have one writer, the main session: `app_routes.dart`, `app_router.dart`, both translation files, `pubspec.yaml`, `injection.config.dart`, `android/`, `ios/`, `AGENTS.md`, and `.agents/` (except the subagent's own file). The subagent writes what it needs in `.agents/prompts/tasks/<feature>.pending.md`:

```markdown
## routes
- profile → '/profile' → ProfileScreen
## translations
- "edit_profile": "تعديل الحساب" / "Edit profile"
## packages
- none
## blocked
- no endpoint for deleting the account
```

What to tell each subagent:

- The full path of the app, its feature, its task file, and to read `AGENTS.md` first.
- The files it may write: `lib/features/<feature>/`, `test/features/<feature>/`, and its `pending.md`.
- `device_id` is the notification token; a session ends through `SessionManager`; payment pages through `PaymentWebViewScreen`. Only the ones its feature has.
- `flutter analyze` on its own files. **Not** `flutter test` and not `build_runner`: two of them at once in one project break each other.
- To review its work by `post-feature-review` and return: files, what is blocked, what it did not check.

After each one, the main session:

1. Puts the pending routes, texts, and packages in place.
2. Runs `dart run build_runner build`, `flutter analyze`, and `flutter test`.
3. Opens the screens and compares them with Figma, in Arabic and English.
4. Goes through the tables in `feature-test` that fit the feature.
5. Marks the row in `_schedule.md`.

A report from a subagent is not a check. The feature is done after these steps.

# review-and-motion.md — Screenshot review, button flows, token audit, motion

Run after features are implemented (phase 7) and before phase 9. "Matches Figma" must be proven with **rendered screenshots**, not by reading code. Templates live in `templates/` — copy them and replace `<pkg>` / `<FontFamily>`.

---

## 1 — Screenshot capture loop

Copy:

| Template | To |
|----------|-----|
| `templates/dart_test.yaml` | project root (skips tag `capture` in normal runs) |
| `templates/test/screenshots/screens_capture_test.dart` | `test/screenshots/` |
| `templates/test/screenshots/capture.sh` | `test/screenshots/` (`chmod +x`) |

Rules:

- Render at **375×812 @3x** (`tester.view.physicalSize = size * 3`), safe area top 44 / bottom 34 (`FakeViewPadding(top: 132, bottom: 102)`).
- Load the real fonts (`FontLoader`) or text renders as boxes.
- **One process per screen** (`capture.sh` loops `--plain-name`). A shared `Go.navigatorKey` makes every test after the first render blank in one process.
- Run with `flutter test --run-skipped --tags capture --update-goldens`.
- The test renderer draws `BoxShadow` **without blur** — hard shadows in captures are expected, not a bug.
- `flutter_svg` cannot render SVG `<filter>` (blur/glow). Draw those effects in code (`ImageFiltered`, `BoxShadow`, gradients).
- Compare: `get_screenshot` of the Figma node next to the capture (PIL side-by-side composite). Write findings per screen in `.cursor/prompt/tasks/<feature>.review.md` (spacing, order, asset, colour, text). Fix, recapture, repeat until no diffs.

## 2 — Every button has a flow test

Copy `templates/test/flows/flow_harness.dart` to `test/flows/`. Write **one `testWidgets` per file** per journey (same navigator-key reason).

- Each test taps through: splash → auth / guest → each tab → every visible button on the screen → asserts the target route or sheet.
- Guest mode: every protected action shows the "login required" dialog and returns to the same place after login.
- A button with no destination in Figma gets a TODO in `_buttons.pending.md`, never a silent `onTap: () {}`.
- Gate: `flutter test test/flows` green.

## 3 — Token audit

Against the design-token handoff (colours, typography, radii, shadows, icons):

- Every Figma colour → `AppPalette` primitive → semantic `AppColors` token. No raw hex in widgets.
- Gradients, scrims and shadows are tokens too (`splashGradient`, `scrim`, `cardShadow`, dark variants).
- Text styles use **exact Figma size / line height** (see [figma-fidelity.md](figma-fidelity.md)).
- Icons: exported Figma assets only; no `Icons.*` substitutes.
- Write the result to `.cursor/prompt/tasks/_token_audit.md`.

## 4 — Motion kit

Copy `templates/kit/app_motion.dart`, `reveal.dart`, `pressable.dart` into `lib/src/core/widgets/kit/` (or the project's kit folder).

| Piece | What |
|-------|------|
| `AppMotion` | Curve `Cubic(0.22, 1, 0.36, 1)`; durations fast 200 / base 300 / smooth 450 / slow 600 ms; stagger 60 ms (max 8 items); `reduced(context)` + `of(context, d)` return zero when reduce-motion is on; `sheet(context)` AnimationStyle; `selectionTick()` / `confirmTick()` haptics |
| `Reveal` | one-shot fade + 16 px rise, delayed by `index` × `AppMotion.stagger` |
| `Pressable` | scale 0.97 on press + haptic, wraps every tappable card/button |
| Tabs | `_TabFade` cross-fade between root tabs (no slide) |
| Routes | `RouterConstants` transition 450 ms in / 300 ms out with `AppMotion.curve` |

All motion must be off when reduced motion is on. Do not animate on every rebuild — only on first build / route enter.

## 5 — Done

- Captures for every frame reviewed and `*.review.md` closed.
- `test/flows` green, `_buttons_audit.md` written.
- `_token_audit.md` written.
- Motion kit used on lists, cards and buttons app-wide.

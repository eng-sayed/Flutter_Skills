# figma-fidelity.md — Every phone frame, pixel-faithful

A feature is not done until **every phone FRAME** assigned to it is implemented, reachable from splash, and checked against its Figma screenshot.

## Before writing UI

For each frame:

1. `get_design_context` and `get_screenshot` on that node (load `/figma-design-to-code` first).
2. Export every fill that is an image, SVG, PNG, or GIF with Figma export / `download_figma_images`. Save **unchanged** into `assets/svg/app_svg/` or `assets/images/`. Do not redraw, recolor, simplify, or replace with `Icons.*`.
3. If a back control exists in the frame, use that exported glyph (size and asset from Figma). Do not substitute a different chevron.
4. State variants (empty, selected, error, success) are their own frames or explicit states on the same screen. Do not drop them.

## While writing UI

- Tokens only: `AppColors`, `AppSize` / `AppPadding` / `AppCircular`, `AppAssets`, `LocaleKeys`.
- RTL: `start` / `end`. First `Row` child is the physical right in Arabic.
- Font sizes: use the **exact Figma size and line height** (`height = lineHeight / fontSize`) in `AppTextStyles`. The old "reduce 1–2 / reduce 2" rule is dropped: it made every screen look off next to Figma. Padding also exact.
- Font weights must map to real font files (Light 300 / Regular 400 / Medium 500 / Bold 700 / Black 900). Check `FontWeightManager` — the base had medium/regular swapped.
- Glyph-only text (`•`, `%`, `+`) goes through `AppSymbols`, not `lang.json`.
- Bidi: numbers, phones, dates and `+` inside Arabic text get an explicit `TextDirection` (or `\u200E`).
- No hardcoded Arabic/English in widgets. Keys go through the orchestrator `lang.json` (`<feature>.pending.md`).

## Done means

- **Rendered** screenshot compared with the Figma screenshot (spacing, order, assets, colors) using the capture loop in [review-and-motion.md](review-and-motion.md) §1. Reading the code is not a check.
- Every button on the frame works (flow test in `test/flows`).
- Loading, empty, and error states exist for every API-backed screen.
- The frame’s row in `.cursor/prompt/tasks/_coverage.md` is `done`.

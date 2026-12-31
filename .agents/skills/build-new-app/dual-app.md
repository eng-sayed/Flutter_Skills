# Two apps in one request

Only when the project name splits on `,` or `،` into **exactly two** names. The first is app A, the second app B. Keep the names as written. More than two: stop and ask. Two apps without two names: ask for the names.

Each app is its own folder in `<apps>`. Not two flavors, not one repo.

## Shared or separate

| Input | Default |
|---|---|
| Names, store id, Figma, splash | Separate |
| Firebase | Separate apps. Never copy `google-services.json` or `GoogleService-Info.plist` from the other one |
| Fonts, colors, icons, Postman, API addresses | Both, unless the user gives one to a single app |
| Delete `macos/` and `web/` | Both |

## Ask once

Do not copy anything until both apps have these:

```
App A — <name_a>              App B — <name_b>
- Display name (ar / en)      - Display name (ar / en)
- Store id                    - Store id
- Figma URL                   - Figma URL
- Splash URL                  - Splash URL

For both (say if one differs):
- Colors, fonts, icons
- API addresses (dev / staging / prod)
- Postman collection
```

## Order

1. Pre-flight once in `<base>`. Neither folder may exist.
2. Copy both.
3. App A, phases 2 to 8. Then app B, phases 2 to 8. Never edit one while working on the other, and never point a subagent at the other.

Overlay template in phase 4: `elsaidy` for the customer app, `fanni` for the provider app.

One progress list and one report for each app: folder, ids, features, checks.

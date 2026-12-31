# Phase 4: infrastructure and rules

Everything is in the **new** app. Order: 4.1 to 4.7, then Firebase (4.8) when its project is known, then 4.9.

**Already in the template. Do not add it again or a package that does it:**

| Need | Is |
|---|---|
| Toasts, scaffold, buttons, fields, one-time code | `AppNotifier`, `AppScaffold`, `AppButton`, `AppTextField`, `AppOtpField` |
| Choosing or taking a photo, with its permission texts | `AppImagePicker` |
| Clearing the user's data at logout | `SessionCleanup` |
| Last answer first and offline, sending later | `onCached`, `queueOffline` (skill `api-pipeline`) |
| Token refresh, retry, cancelling | `DioClient` and its interceptors |
| Flavors and keys | `--flavor` with `env/<flavor>.env` |

The whole list is in `custom-widgets`.

Phone and number fields take both `ArabicNumbersFormatter()` and `NumberOnlyFormatter()`, in this order. The second one alone deletes `٠-٩` instead of converting them.

## 4.1 Session

```bash
S=.agents/skills/build-new-app/template
mkdir -p lib/core/session test/core/session
cp $S/lib/core/session/session_manager.dart lib/core/session/
cp $S/test/core/session/session_manager_test.dart test/core/session/
```

Copy from the new app's own `template/`: the rename changed its imports. The other copies below use the same `$S`.

`SessionManager.endSession` calls `UserCubit.logout`, leaves the guarded screens, and shows why. Two connections to make:

`lib/core/network/parser/response_parser.dart`, for the PHP key `blocked`:

```dart
/// Wired from `main`, so the network layer does not import GetIt.
static void Function()? onBlocked;

case PhpResponseKeys.blocked:
  onBlocked?.call();
  return Left(BlockedFailure(customMessage: env.msg));
```

`lib/main.dart`, in place of the `sessionExpired` that is there:

```dart
AuthInterceptor.sessionExpired = () =>
    SessionManager.instance.endSession(SessionEndReason.unauthenticated);
ResponseParser.onBlocked = () {
  // Without a token it is the login screen's own answer.
  if (!TokenStorage.instance.hasAccessToken) return;
  unawaited(SessionManager.instance.endSession(SessionEndReason.blocked));
};
```

- Add `account_deleted` to both translation files.
- It goes to `AppRoutes.splash`. Change that to the login route in the `auth` feature.
- Logout and delete account: call the API first, while the token is there, then `endSession`.
- `NeedActiveFailure` opens the activation screen. It does not end the session.

## 4.2 Dropdown as a sheet

In `lib/core/widgets/inputs/app_dropdown.dart` the list opens as a bottom sheet of at least a third of the screen. Make `maxHeight` nullable without a default, and use `modalBottomSheet` in both `_popup` and `_multi`:

```dart
static const double sheetMinHeightFactor = 1 / 3;
static const double sheetMaxHeightFactor = 0.75;

/// At least a third of the screen, so that two items do not open a strip.
BoxConstraints _sheet(BuildContext context) {
  final screen = MediaQuery.sizeOf(context).height;
  final min = screen * sheetMinHeightFactor;
  final max = maxHeight ?? screen * sheetMaxHeightFactor;
  return BoxConstraints(minHeight: min, maxHeight: max < min ? min : max);
}

PopupProps.modalBottomSheet(
  showSearchBox: showSearchBox,
  fit: FlexFit.loose,
  constraints: _sheet(context),
)
```

`MultiSelectionPopupProps.modalBottomSheet` also takes `textDirection: Directionality.of(context)`; its default is left to right. The package already lifts the sheet above the keyboard. Add a test for a short and a long list next to the ones in `test/core/widgets/app_dropdown_test.dart`.

## 4.3 Static pages

Privacy, terms, about:

```bash
flutter pub add flutter_widget_from_html_core
mkdir -p lib/core/widgets/html
cp $S/lib/core/widgets/html/*.dart lib/core/widgets/html/
cp $S/test/core/widgets/app_html_widget_test.dart test/core/widgets/
```

One screen for all of them: `StaticPageScreen(title:, html:)`. Web, phone, and mail links open; others are ignored. Do not use `flutter_html`: 3.0.0 does not compile with the current `html` package.

## 4.4 Payment, only if the app has it

```bash
flutter pub add webview_flutter dev:webview_flutter_platform_interface
mkdir -p lib/core/widgets/webview
cp $S/lib/core/widgets/webview/payment_webview_screen.dart lib/core/widgets/webview/
cp $S/test/core/widgets/payment_webview_screen_test.dart test/core/widgets/
```

- `statusOf` turns the gateway's return addresses into a `PaymentStatus`. They come from the backend's contract; without it the item is blocked.
- The result is not proof. Ask the backend for the order's state before showing it as paid, also when the user just closed the page.
- No card fields and no payment SDK unless the user asks. Secret keys stay on the server.

## 4.5 Pictures

The iOS texts for camera and photos are in `Info.plist` already: make them say what **this** app uses the pictures for. Do not add the keys again, and no Android permission is needed.

Crop only if Figma has it: `image_cropper`, with its Android activity from the package's current docs.

## 4.6 Choosing a place on the map, only if Figma has it

For "حدد الموقع" and address forms. Items on a map are the skill `map-feature`.

```bash
flutter pub add google_maps_flutter geolocator geocoding
mkdir -p lib/core/location test/core/location
cp $S/lib/core/location/*.dart lib/core/location/
cp $S/test/core/location/location_picker_test.dart test/core/location/
```

- `LocationPickerScreen` returns a `PickedLocation`: the point and its address. Pass `initial` when the user edits a saved address.
- Add `location_pick`, `location_current`, and `location_unavailable` to both translation files.
- Uncomment the two location permissions in `AndroidManifest.xml` and `NSLocationWhenInUseUsageDescription` in `Info.plist`, with this app's reason.
- The key: "Keys in native files" in `pubspec-manager`. Maps SDK for Android and for iOS must both be on for it.
- The permission is asked when the user taps "my location", not when the map opens.
- Make the bar and the buttons look like Figma; keep the controller.

## 4.7 Language

The chosen language is saved, and Arabic is the default. A language screen calls `context.setLocale(...)` and nothing else. The server gets the language with every request.

## 4.8 Firebase and notifications

Do not write the Firebase files by hand. Without a project from the user: leave this section, keep the code commented, and put it in the report.

1. Tell the user which apps will be created in their project (Android and iOS, three flavors each) and wait for the yes. They sign in themselves with `firebase login`.
2. Follow "Firebase" in `docs/PROJECT_SETUP.md`: the packages, the Gradle lines, and one run for each flavor.
3. Follow `notifications`: uncomment the code, the Android permissions, and the iOS capability. Fill `NotificationDestinations.routesByType` when the screens exist.
4. In `requestToken`, return null when Firebase throws: iOS has no token until Apple answers.
5. At logout the phone must stop getting this user's notifications. In `main.dart`, before `UserCubit.init`:

```dart
SessionCleanup.instance.register(
  'push token',
  FirebaseMessaging.instance.deleteToken,
);
```

**`device_id`** in a Postman body is the notification token, not a phone id: `await NotificationManager.instance.requestToken() ?? ''`, read in the repository implementation. It is empty until Firebase is on. When the token changes (`onTokenRefresh`), send it again if someone is signed in and the API has an endpoint for it.

## 4.9 Rules of the new app

One place for every AI tool: `AGENTS.md` and `.agents/`. Do not copy rules into a tool's own folder.

1. **Overlay.** Create `.agents/rules/<pkg>-project-contract.md` from `.agents/rules/templates/` (`elsaidy` for a customer app, `fanni` for a provider app) and fill the font, the icon and asset registries, and the tab and auth shells. Import it in `CLAUDE.md` and `GEMINI.md` next to the base contract.
2. **`custom-widgets`.** Add a row for every shared widget or service this phase created. `rules_audit` fails without it.
3. **`AGENTS.md`**, under "Rules that always apply", only the lines that are true for this app:
   - A session ends only through `SessionManager.endSession`.
   - `device_id` is the notification token.
   - Static pages use `StaticPageScreen`.
   - Payment pages use `PaymentWebViewScreen`, and the backend confirms the result.
4. **Remove what is about the template:** the folder `.agents/skills/build-new-app`, its row and the section "New app from this template" in `AGENTS.md`, its mentions in `project-setup` and `fix-structure`, and its lines in `tool/rules_audit_allow.txt`.

End of the phase:

```bash
dart run build_runner build
dart format lib test
flutter analyze
flutter test
dart run tool/rules_audit.dart
```

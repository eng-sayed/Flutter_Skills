#!/usr/bin/env python3
"""scan.py <flutter-project> : why push notifications may not arrive, show, or open the right screen.

Reads only. Never prints keys or tokens. FAIL breaks delivery or opening, exit 1.
CHECK depends on the app or on something outside the repo.
"""
import json, plistlib, re, sys
import xml.etree.ElementTree as ET
from pathlib import Path

if len(sys.argv) != 2 or not (Path(sys.argv[1]) / "pubspec.yaml").is_file():
    sys.exit("usage: scan.py <flutter-project>  (needs pubspec.yaml)")
ROOT = Path(sys.argv[1]).resolve()
failed = 0


def say(level, text, where=""):
    global failed
    failed += level == "FAIL"
    print(f"{level:<5} {text}" + (f"  [{where}]" if where else ""))


read = lambda p: p.read_text(encoding="utf-8", errors="ignore") if p.is_file() else ""
blank = lambda m: re.sub(r"[^\n]", " ", m.group())
m = re.search(r"^dependencies:[^\n]*\n((?:[ \t#][^\n]*\n|\n)*)", read(ROOT / "pubspec.yaml") + "\n", re.M)
deps = set(re.findall(r"^  ([a-z0-9_]+):", m.group(1), re.M)) if m else set()
code = {}
for p in sorted((ROOT / "lib").rglob("*.dart")):
    s = re.sub(r"/\*.*?\*/", blank, read(p), flags=re.S)
    code[p] = re.sub(r"(?<![:\w])//[^\n]*", blank, s)


def find(rx, flags=0):
    for p, s in code.items():
        x = re.search(rx, s, flags)
        if x:
            return f"{p.relative_to(ROOT)}:{s.count(chr(10), 0, x.start()) + 1}"
    return ""


fcm, local = "firebase_messaging" in deps, "flutter_local_notifications" in deps
print("packages:", ", ".join(sorted(d for d in deps if re.search(r"notif|messaging|onesignal|callkit", d))) or "none")
if not fcm:
    other = deps & {"awesome_notifications_fcm", "onesignal_flutter", "pusher_beams"}
    if other:
        print(f"This app uses {', '.join(other)}: only the platform part below applies. Follow that package's own guide for Dart.")
    else:
        say("FAIL", "no push package in pubspec.yaml")
if fcm and "awesome_notifications_fcm" in deps:
    say("FAIL", "firebase_messaging and awesome_notifications_fcm together: both want the same messages. Keep one")

# ---- Dart ----------------------------------------------------------------
if fcm:
    print("\n## Dart")
    if not find(r"Firebase\.initializeApp"):
        say("FAIL", "Firebase.initializeApp is never called")
    x = None
    for p, s in code.items():
        x = re.search(r"onBackgroundMessage\(\s*([\w.]+|\()", s)
        if x:
            break
    if not x:
        say("CHECK", "no onBackgroundMessage: fine if the server always sends a notification block")
    elif x.group(1) == "(" or "." in x.group(1):
        say("FAIL", "the background handler must be a top-level function, not a closure or a class member", str(p.relative_to(ROOT)))
    else:
        h = x.group(1)
        top = [(q, y) for q, s in code.items() for y in [re.search(rf"^(?:Future<\w+>|FutureOr<void>|void|dynamic)?[ ]*{h}\s*\(\s*RemoteMessage", s, re.M)] if y]
        if not top:
            say("FAIL", f"{h} is not a top-level function: it does not run when the app is closed")
        else:
            q, y = top[0]
            where = f"{q.relative_to(ROOT)}:{code[q].count(chr(10), 0, y.start()) + 1}"
            before = code[q][:y.start()].rstrip().rsplit("\n", 1)[-1]
            say(*(("ok", f"background handler {h}") if "vm:entry-point" in before else
                  ("FAIL", f"{h} has no @pragma('vm:entry-point'): release builds may drop it")), where)
    for rx, level, text in (
        (r"requestPermission\(|requestNotificationsPermission\(|Permission\.notification", "FAIL", "the notification permission is never requested (iOS, Android 13+)"),
        (r"\bonMessage\b", "FAIL", "onMessage is not used: nothing shows while the app is open"),
        (r"onMessageOpenedApp", "FAIL", "onMessageOpenedApp is not used: a tap with the app in the background opens no screen"),
        (r"getInitialMessage\(", "FAIL", "getInitialMessage is not used: a tap with the app closed opens no screen"),
        (r"onTokenRefresh|onRegistered", "CHECK", "the token change is not watched: the server keeps an old one"),
        (r"getAPNSToken\(", "CHECK", "getAPNSToken is not checked before getToken: on iOS getToken can fail on first launch"),
        (r"deleteToken\(|unregister\w*\(", "CHECK", "no deleteToken: make sure sign-out removes the token on the server, or the next user gets these messages"),
        (r"setForegroundNotificationPresentationOptions", "CHECK", "no setForegroundNotificationPresentationOptions: iOS shows nothing while the app is open unless a local notification is made"),
    ):
        w = find(rx)
        say("ok", rx.replace("\\b", "").split("|")[0].replace("\\(", "").replace("\\", ""), w) if w else say(level, text)
    if local and find(r"setForegroundNotificationPresentationOptions\([^;]*alert:\s*true", re.S) and find(r"\bonMessage\b") and not find(r"\.notification\s*[!=]=\s*null|Platform\.isAndroid"):
        say("CHECK", "iOS may show two banners while the app is open: FCM's own and the local one")
    if find(r"(print|log|debugPrint)\([^;\n]*token", re.I):
        say("CHECK", "the device token is written to the log: remove it from release builds", find(r"(print|log|debugPrint)\([^;\n]*token", re.I))

# ---- Android -------------------------------------------------------------
senders = {}
A = ROOT / "android/app"
if A.is_dir():
    print("\n## Android")
    gradle = read(A / "build.gradle.kts") + read(A / "build.gradle")
    ids = set(re.findall(r"applicationId\s*=?\s*[\"']([\w.]+)", gradle))
    suffix = set(re.findall(r"applicationIdSuffix\s*=?\s*[\"']([\w.]+)", gradle))
    files = [p for p in [A / "google-services.json", *A.glob("src/*/google-services.json")] if p.is_file()]
    options = [p for p in code if "FirebaseOptions" in code[p]]
    if not files and not options and fcm:
        say("FAIL", "no google-services.json and no FirebaseOptions in Dart")
    for f in files:
        try:
            g = json.loads(read(f))
        except ValueError:
            say("FAIL", "google-services.json is not valid JSON", str(f.relative_to(ROOT)))
            continue
        senders[str(f.relative_to(ROOT))] = str(g.get("project_info", {}).get("project_number", ""))
        pk = {c.get("client_info", {}).get("android_client_info", {}).get("package_name") for c in g.get("client", [])}
        miss = [i for i in ids if i not in pk]
        if f.parent == A and miss:
            say("CHECK" if len(ids) > 1 or suffix else "FAIL", f"google-services.json has no client for {', '.join(miss)}")
        elif f.parent == A:
            say("ok", "google-services.json matches the application id")
    if files and not re.search(r"com\.google\.gms\.google-services", gradle) and not options:
        say("FAIL", "the google-services Gradle plugin is not applied in android/app")
    M = A / "src/main/AndroidManifest.xml"
    NS = "{http://schemas.android.com/apk/res/android}"
    try:
        man = ET.parse(M).getroot()
    except (ET.ParseError, OSError):
        man = None
        say("FAIL", "AndroidManifest.xml does not parse")
    if man is not None:
        for e in man.iter("uses-permission"):
            if e.get(NS + "name") == "android.permission.POST_NOTIFICATIONS" and e.get("{http://schemas.android.com/tools}node") == "remove":
                say("FAIL", "POST_NOTIFICATIONS is removed in the manifest: Android 13+ shows nothing")
        meta = {e.get(NS + "name"): e.get(NS + "value") or e.get(NS + "resource") for e in man.iter("meta-data")}
        ch = meta.get("com.google.firebase.messaging.default_notification_channel_id")
        made = set()
        for s in code.values():
            for y in re.finditer(r"Android(?:NotificationChannel|NotificationDetails)\(\s*(?:id:\s*)?(['\"][^'\"]+['\"]|[\w.]+)", s):
                v = y.group(1)
                if v[0] in "'\"":
                    made.add(v[1:-1])
                else:
                    for t in code.values():
                        made |= set(re.findall(rf"\b{re.escape(v.split('.')[-1])}\s*=\s*['\"]([^'\"]+)", t))
        if ch and ch.startswith("@string/"):
            for p in A.glob("src/*/res/values/*.xml"):
                z = re.search(rf'name="{re.escape(ch[8:])}"[^>]*>([^<]+)<', read(p))
                ch = z.group(1) if z else ch
        if fcm and not ch:
            say("CHECK", f"no default channel in the manifest: background messages without android.channel_id use a low-key 'Miscellaneous' channel. Channels in Dart: {', '.join(sorted(made)) or 'none'}")
        elif ch and made and ch not in made:
            say("FAIL", f"the manifest's default channel '{ch}' is never created in Dart ({', '.join(sorted(made))})")
        elif ch:
            say("ok", f"default channel '{ch}'")
        if fcm and "com.google.firebase.messaging.default_notification_icon" not in meta:
            say("CHECK", "no default notification icon: Android draws the launcher icon as a plain white or grey shape. Add a white, transparent one")
    if local and re.search(r"flutter_local_notifications", " ".join(deps)) and gradle and not re.search(r"[cC]oreLibraryDesugaringEnabled", gradle):
        say("CHECK", "core library desugaring is off: flutter_local_notifications needs it")

# ---- iOS -----------------------------------------------------------------
I = ROOT / "ios"
if I.is_dir():
    print("\n## iOS")
    pbx = read(I / "Runner.xcodeproj/project.pbxproj")
    app_blocks = [b for b in re.findall(r"buildSettings = \{(.*?)\n\t\t\t\};\n\t\t\tname = (\w[\w-]*|\"[^\"]+\");", pbx, re.S) if "INFOPLIST_FILE = " in b[0] and "Runner/Info" in b[0]]
    ent_ok = bool(app_blocks)
    for b, name in app_blocks:
        e = re.search(r"CODE_SIGN_ENTITLEMENTS = \"?([^\";]+)", b)
        path = I / e.group(1).replace("$(SRCROOT)/", "") if e else None
        if not e:
            ent_ok = False
            say("FAIL", f"build configuration {name} has no entitlements file: no push in that build")
        elif "aps-environment" not in read(path):
            ent_ok = False
            say("FAIL", f"aps-environment is missing in {e.group(1)} ({name}): add the Push Notifications capability")
    if ent_ok:
        say("ok", "Push Notifications capability in every build configuration")
    try:
        info = plistlib.loads((I / "Runner/Info.plist").read_bytes())
    except Exception:
        info = {}
        say("FAIL", "Info.plist does not parse")
    if "remote-notification" not in (info.get("UIBackgroundModes") or []):
        say("CHECK", "no remote-notification background mode: data-only messages do not wake the app")
    if info.get("FirebaseAppDelegateProxyEnabled") in (False, "NO", "0"):
        say("CHECK", "FirebaseAppDelegateProxyEnabled is off: AppDelegate has to pass the APNs token to Messaging by hand")
    bundle = {b for blk, _ in app_blocks for b in re.findall(r"PRODUCT_BUNDLE_IDENTIFIER = \"?([\w.\-]+)", blk)}
    G = [p for p in I.rglob("GoogleService-Info*.plist") if "Pods" not in p.parts and "build" not in p.parts]
    for g in G:
        try:
            d = plistlib.loads(g.read_bytes())
        except Exception:
            say("FAIL", "GoogleService-Info.plist does not parse", str(g.relative_to(ROOT)))
            continue
        senders[str(g.relative_to(ROOT))] = str(d.get("GCM_SENDER_ID", ""))
        if bundle and d.get("BUNDLE_ID") not in bundle:
            say("CHECK" if len(G) > 1 or len(bundle) > 1 else "FAIL", "GoogleService-Info.plist is for another bundle id", str(g.relative_to(ROOT)))
    if G and "GoogleService-Info" not in pbx and not any("FirebaseOptions" in s for s in code.values()):
        say("FAIL", "GoogleService-Info.plist is not in the Runner target")
    if fcm and not G and not any("FirebaseOptions" in s for s in code.values()):
        say("FAIL", "no GoogleService-Info.plist and no FirebaseOptions in Dart")
    d = read(I / "Runner/AppDelegate.swift")
    if re.search(r"didRegisterForRemoteNotificationsWithDeviceToken", d) and not re.search(r"super\.application\([^)]*didRegister|apnsToken", d):
        say("FAIL", "AppDelegate takes the APNs token and does not pass it on (super or Messaging.messaging().apnsToken)")
    if re.search(r"userNotificationCenter\([^{]*willPresent", d) and "super.userNotificationCenter" not in d:
        say("CHECK", "AppDelegate handles willPresent itself: Flutter's plugins do not get it")
if len(set(filter(None, senders.values()))) > 1:
    say("CHECK", f"the Firebase files belong to different projects ({', '.join(senders)}): right for flavors only")

print("""
## Not in the repo, check in the consoles
CHECK Firebase console > Cloud Messaging has an APNs key (.p8) for this iOS app, with the right Team ID
CHECK App ID on the Apple portal has Push Notifications, and the profile was made after that
CHECK the server sends with the same Firebase project, and removes tokens that come back UNREGISTERED""")
print(f"\nRESULT: {failed} FAIL")
sys.exit(1 if failed else 0)

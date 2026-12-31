#!/usr/bin/env python3
"""scan.py <flutter-project> : looks for common App Store / Google Play rejection causes.

Reads only, changes nothing. Prints file:line, never the line itself (it may hold a key).
FAIL  = very likely rejected or crashes in review   -> exit 1
CHECK = depends on what the app does: a person or an agent has to decide
A pattern search proves that a word is there, not that the feature works.
"""
import plistlib, re, sys
import xml.etree.ElementTree as ET
from pathlib import Path

if len(sys.argv) != 2 or not (Path(sys.argv[1]) / "pubspec.yaml").is_file():
    sys.exit("usage: scan.py <flutter-project>  (needs pubspec.yaml)")
ROOT = Path(sys.argv[1]).resolve()
failed = 0


def say(level, text, where=()):
    global failed
    failed += level == "FAIL"
    print(f"{level:<5} {text}")
    for w in list(where)[:5]:
        print(f"        {w}")
    if len(where) > 5:
        print(f"        ... and {len(where) - 5} more")


def read(p):
    try:
        return p.read_text(encoding="utf-8", errors="ignore")
    except OSError:
        return ""


def blank(m):
    return re.sub(r"[^\n]", " ", m.group())


# ---- sources -------------------------------------------------------------
def section(name):
    m = re.search(rf"^{name}:[^\n]*\n((?:[ \t#][^\n]*\n|\n)*)", read(ROOT / "pubspec.yaml") + "\n", re.M)
    return set(re.findall(r"^  ([a-z0-9_]+):", m.group(1), re.M)) if m else set()


deps = section("dependencies")
IOS = (ROOT / "ios").is_dir()
code, texts = {}, {}
for p in sorted((ROOT / "lib").rglob("*.dart")):
    raw = read(p)
    # Generated names (an icon called delete_account) prove nothing about the app.
    if re.search(r"\.(g|gen|gr|freezed|config|mocks)\.dart$", p.name) or re.search(r"^// GENERATED CODE", raw[:600], re.M | re.I):
        continue
    s = re.sub(r"/\*.*?\*/", blank, raw, flags=re.S)
    code[p] = re.sub(r"(?<![:\w])//[^\n]*", blank, s)
found = [p for d in ("lib", "assets", "asset", "l10n", "translations", "lang") for p in (ROOT / d).rglob("*")]
for p in sorted(found):
    if p.suffix not in (".json", ".arb") or not p.is_file() or p.stat().st_size > 2_000_000:
        continue
    r = p.relative_to(ROOT)
    if re.search(
            r"(^|[/_.-])(ar|en|l10n|lang|locale|translations?|i18n)([/_.-]|$)", str(r), re.I):
        texts[p] = read(p)


def find(rx, files):
    rx, out = re.compile(rx, re.I), []
    for p, s in files.items():
        for m in rx.finditer(s):
            out.append(f"{p.relative_to(ROOT)}:{s.count(chr(10), 0, m.start()) + 1}")
    return list(dict.fromkeys(out))


both = {**code, **texts}
has = lambda *names: sorted(deps & set(names))
if not code:
    sys.exit("no Dart files in lib/ : nothing to review here (a workspace? pass the app's own folder)")
print(f"{ROOT.name}: {len(code)} Dart files, {len(texts)} translation files, {len(deps)} dependencies\n")

# ---- account -------------------------------------------------------------
print("## Account")
signup = find(r"sign_?up|register_?(screen|view|page|user|cubit|bloc|controller|usecase)|create_?account|createUserWith|إنشاء حساب|انشاء حساب", both)
social = has("google_sign_in", "flutter_facebook_auth", "twitter_login", "flutter_login_facebook", "linkedin_login")
login = signup or social or find(r"log_?in|sign_?in|تسجيل الدخول", code)
DEL = r"(delete|remove|close)_?(my_?|user_?|the_?)?(account|user|profile)|(delete|remove) (my |your )?account|حذف (ال)?حساب"
delete_code, delete_text = find(DEL, code), find(DEL, texts)
if signup or social:
    if delete_code:
        say("CHECK", "account deletion is in the code: try it in the app. It has to delete, not deactivate", delete_code)
    elif delete_text:
        say("CHECK", "account deletion found in the translations only: follow that key to a screen that really deletes (Apple 5.1.1(v), Google 13327111)", delete_text)
    else:
        say("FAIL", "people can sign up but nothing deletes the account (Apple 5.1.1(v), Google 13327111)", signup)
    say("CHECK", "Google Play also needs a public web link where people ask for account deletion")
elif login:
    say("CHECK", "login without sign-up found: if accounts are created anywhere in the app, it needs account deletion", login)
if login:
    say("CHECK", "reviewers need a working demo account, and a way past any OTP sent to a real phone (Apple 2.1, Google 9859455)")
apple = has("sign_in_with_apple", "the_apple_sign_in") or find(r"AppleAuthProvider|OAuthProvider\(\s*['\"]apple\.com", code)
if IOS and social and not apple:
    say("FAIL", f"{', '.join(social)} without an equivalent private login such as Sign in with Apple (Apple 4.8, read its exemptions)")
if IOS and apple:
    ent = [p for p in (ROOT / "ios").glob("**/*.entitlements") if "Pods" not in p.parts]
    if not any("com.apple.developer.applesignin" in read(p) for p in ent):
        say("FAIL", "Sign in with Apple is used but the entitlement is missing in ios/")
    say("CHECK", "deleting an account has to revoke the Sign in with Apple token (server side)")

# ---- privacy -------------------------------------------------------------
print("\n## Privacy")
pol = find(r"privacy|الخصوصية", both)
if pol:
    say("CHECK", "privacy policy is mentioned: open it in the app, the page has to load and name this app", pol)
else:
    say("FAIL", "no privacy policy anywhere in the app (Apple 5.1.1(i), Google 10144311)")

plist, X = {}, ROOT / "ios/Runner/Info.plist"
if X.is_file():
    try:
        plist = plistlib.loads(X.read_bytes())
    except Exception as e:
        say("FAIL", f"Info.plist does not parse: {type(e).__name__}")
NEEDS = {
    "NSCameraUsageDescription": has("camera", "mobile_scanner", "qr_code_scanner", "qr_code_scanner_plus") or
                                (has("image_picker") and find(r"ImageSource\.camera", code)),
    "NSPhotoLibraryUsageDescription": has("image_picker", "photo_manager", "wechat_assets_picker", "multi_image_picker_view"),
    "NSLocationWhenInUseUsageDescription": has("geolocator", "location", "flutter_background_geolocation"),
    "NSMicrophoneUsageDescription": has("record", "flutter_sound", "speech_to_text", "agora_rtc_engine", "flutter_webrtc", "audio_waveforms"),
    "NSSpeechRecognitionUsageDescription": has("speech_to_text"),
    "NSFaceIDUsageDescription": has("local_auth"),
    "NSContactsUsageDescription": has("flutter_contacts", "contacts_service", "fast_contacts"),
    "NSBluetoothAlwaysUsageDescription": has("flutter_blue_plus", "flutter_reactive_ble"),
    "NSUserTrackingUsageDescription": has("app_tracking_transparency"),
}
if plist:
    for key, why in NEEDS.items():
        if why and not str(plist.get(key, "")).strip():
            say("FAIL", f"{key} is missing: iOS closes the app when it asks ({', '.join(why)})")
    for key, val in plist.items():
        if not (key.startswith("NS") and key.endswith("UsageDescription")):
            continue
        val = str(val).strip()
        if val and (len(val.split()) < 5 or re.search(r"lorem|todo|\btest\b|your app|this app (needs|requires) access", val, re.I)):
            say("CHECK", f"{key} is too general: say what the app does with it, with an example (Apple 5.1.1(ii))")
        if key in NEEDS and not NEEDS[key]:
            say("CHECK", f"{key} is declared but no known package here uses it: remove it if nothing does")

ads = has("google_mobile_ads", "facebook_app_events", "appsflyer_sdk", "adjust_sdk", "applovin_max",
          "unity_ads_plugin", "flutter_branch_sdk", "singular_flutter_sdk", "tiktok_events_sdk")
if IOS and ads and not has("app_tracking_transparency"):
    say("CHECK", f"{', '.join(ads)} without app_tracking_transparency: needed if any of it tracks (Apple 5.1.2)")
if IOS and has("app_tracking_transparency") and not find(r"requestTrackingAuthorization", code):
    say("FAIL", "app_tracking_transparency is installed but the permission is never requested")
ai = has("google_generative_ai", "firebase_ai", "firebase_vertexai", "dart_openai", "chat_gpt_sdk", "flutter_gemini", "anthropic_sdk_dart") or \
    find(r"api\.openai\.com|generativelanguage\.googleapis|api\.anthropic\.com", code)
if ai:
    say("CHECK", "third-party AI: say who gets the data and ask first (Apple 5.1.2), let people report bad output (Google 14094294)", ai)
if (plist.get("NSAppTransportSecurity") or {}).get("NSAllowsArbitraryLoads"):
    say("CHECK", "NSAllowsArbitraryLoads is on: use HTTPS or a per-domain exception")

# ---- content -------------------------------------------------------------
print("\n## Content and payments")
ph = find(r"lorem ipsum|coming soon|under construction|['\"]\s*قريب[اً]+\s*[!.]*\s*['\"]|تحت الإنشاء", both)
if ph:
    say("CHECK", "placeholder or 'coming soon' text (Apple 2.1): remove what a reviewer can reach", ph)
dev = find(r"https?://(localhost|127\.0\.0\.1|10\.0\.2\.2|192\.168\.|[\w.-]*ngrok|(www\.)?example\.com|(staging|dev|test)[.-])", code)
if dev:
    say("CHECK", "development address in the code: make sure the release build does not use it", dev)
other = find(r"google play|play store|\bandroid\b[^'\"\n]{0,20}(app|version)|جوجل بلاي", texts)
if IOS and other:
    say("CHECK", "text names another platform: hide it on iOS (Apple 2.3.10)", other)
UGC = find(r"class \w*(Chat|Comment|CreatePost|AddPost|Community|Story|Stories|AddReview|LiveStream)\w*", code)
if UGC:
    miss = [n for n, r in (("report", r"report_?(user|content|post|comment|message|abuse|chat|review)|complaint"),
                           ("block", r"block_?(user|chat|sender|list|contact)|unblock")) if not find(r, code)]
    say("CHECK", "people can post or chat: needs filtering, report, block and contact details (Apple 1.2, Google 9876937)"
        + (f". No code found for: {' and '.join(miss)}" if miss else ""), UGC)
iap = has("in_app_purchase", "purchases_flutter", "flutter_inapp_purchase", "adapty_flutter", "qonversion_flutter")
gate = has("flutter_stripe", "myfatoorah_flutter", "moyasar", "tap_payment", "go_sell_sdk_flutter", "flutter_paytabs_bridge",
           "paymob_payment", "flutter_paymob", "hyperpay_plugin", "pay", "razorpay_flutter", "flutter_braintree")
web = find(r"class \w*(Payment|Checkout)\w*", code)
sub = find(r"class \w*(Subscription|Package|Premium|Coins?|Course)\w*(Screen|View|Page|Cubit|Bloc)", code)
if gate or web:
    say("CHECK", "card or web payment: fine for physical goods and services only. Digital features need store billing (Apple 3.1.1, Google 9858738)", gate or web)
if sub and not iap:
    say("CHECK", "subscriptions, packages or courses without store billing: decide if what is sold is digital", sub)
if IOS and iap and not find(r"restore_?purchases|restoreTransactions|syncPurchases", code):
    say("FAIL", "in-app purchase without a restore button (Apple 3.1.1)")

# ---- iOS -----------------------------------------------------------------
if IOS:
    print("\n## iOS")
    USES = {"location": has("geolocator", "location", "flutter_background_geolocation", "background_locator_2"),
            "audio": has("just_audio", "just_audio_background", "audio_service", "audioplayers", "agora_rtc_engine", "flutter_webrtc"),
            "voip": has("flutter_callkit_incoming", "flutter_webrtc", "agora_rtc_engine", "zego_uikit_prebuilt_call"),
            "bluetooth-central": has("flutter_blue_plus", "flutter_reactive_ble"),
            "remote-notification": has("firebase_messaging", "onesignal_flutter", "awesome_notifications_fcm")}
    for mode in plist.get("UIBackgroundModes") or []:
        if mode in USES and not USES[mode]:
            say("CHECK", f"background mode '{mode}' with no package that uses it: remove it (Apple 2.5.4)")
        elif mode in ("location", "audio", "voip"):
            say("CHECK", f"background mode '{mode}': explain it in the review notes and show where it is used (Apple 2.5.4)")
    pbx = read(ROOT / "ios/Runner.xcodeproj/project.pbxproj")
    if re.search(r"PRODUCT_BUNDLE_IDENTIFIER = \"?com\.example\.", pbx):
        say("FAIL", "bundle id is still com.example")
    name = str(plist.get("CFBundleDisplayName", ""))
    if plist and (not name or "_" in name):
        say("CHECK", f"name under the icon: '{name or 'not set'}'")
    if "NSLocationAlwaysAndWhenInUseUsageDescription" in plist and "location" not in (plist.get("UIBackgroundModes") or []):
        say("CHECK", "'Always' location text without the background mode: ask for When In Use only")

# ---- Android -------------------------------------------------------------
M = ROOT / "android/app/src/main/AndroidManifest.xml"
if M.is_file():
    print("\n## Android")
    merged = sorted((ROOT / "build/app/intermediates").glob("merged_manifest*/*elease/**/AndroidManifest.xml"),
                    key=lambda p: p.stat().st_mtime)
    src = merged[-1] if merged else M
    if merged and src.stat().st_mtime < max(M.stat().st_mtime, (ROOT / "pubspec.yaml").stat().st_mtime):
        say("CHECK", "the built manifest is older than the project: build the release again, then run this again")
    elif not merged:
        say("CHECK", "read the app's own manifest only. Plugins add permissions too: build a release, then run this again")
    A, perms, app = "{http://schemas.android.com/apk/res/android}", set(), None
    try:
        tree = ET.parse(src).getroot()
        for e in tree:
            if e.tag.startswith("uses-permission") and e.get("{http://schemas.android.com/tools}node") != "remove":
                perms.add(e.get(A + "name", "").rsplit(".", 1)[-1])
        app = tree.find("application")
    except ET.ParseError as e:
        say("FAIL", f"AndroidManifest.xml does not parse: {e}")
    RULES = {
        "READ_MEDIA_IMAGES": "gallery apps only, with a declaration. Otherwise use the photo picker and remove it",
        "READ_MEDIA_VIDEO": "gallery apps only, with a declaration. Otherwise use the photo picker and remove it",
        "MANAGE_EXTERNAL_STORAGE": "file managers, backup, antivirus and similar only, with a declaration",
        "QUERY_ALL_PACKAGES": "use <queries> instead unless seeing all apps is the core feature",
        "ACCESS_BACKGROUND_LOCATION": "core feature only: in-app disclosure, declaration and a video of 30 seconds or less",
        "READ_SMS": "default SMS app only. For OTP use SMS Retriever", "RECEIVE_SMS": "default SMS app only. For OTP use SMS Retriever",
        "SEND_SMS": "default SMS app only. Open the SMS app instead",
        "READ_CALL_LOG": "default phone app only", "WRITE_CALL_LOG": "default phone app only",
        "READ_CONTACTS": "needs a declaration when targeting API 37+, from 27 January 2027. Otherwise the contact picker",
        "USE_FULL_SCREEN_INTENT": "calling and alarm apps only, with a declaration",
        "USE_EXACT_ALARM": "alarm, timer and calendar apps only. Otherwise SCHEDULE_EXACT_ALARM",
        "REQUEST_INSTALL_PACKAGES": "only if installing apps is the core feature",
        "SYSTEM_ALERT_WINDOW": "remove it unless a feature draws over other apps",
        "AD_ID": "answer the advertising ID declaration with Yes, or remove it if there are no ads",
    }
    for p in sorted(perms):
        if p in RULES:
            say("CHECK", f"{p}: {RULES[p]}")
        elif p.startswith("FOREGROUND_SERVICE_"):
            say("CHECK", f"{p}: declare it in Play Console with a description and a video")
    if app is not None and app.get(A + "usesCleartextTraffic") == "true":
        say("CHECK", "usesCleartextTraffic is on: Google asks for encryption in transit, and the Data safety form asks about it")
    gradle = read(ROOT / "android/app/build.gradle.kts") + read(ROOT / "android/app/build.gradle")
    if re.search(r"applicationId\s*=?\s*[\"']com\.example\.", gradle):
        say("FAIL", "applicationId is still com.example")

# ---- data forms ----------------------------------------------------------
print("\n## Evidence for App Privacy / Data safety (references/data-forms.md)")
SDK = {"firebase_messaging": "device ID (push token)", "firebase_analytics": "usage data, device ID", "firebase_crashlytics": "crash data, device ID",
       "sentry_flutter": "crash data", "onesignal_flutter": "device ID", "google_mobile_ads": "device ID, usage data, coarse location",
       "facebook_app_events": "device ID, usage data", "appsflyer_sdk": "device ID, usage data", "google_sign_in": "name, email, user ID",
       "sign_in_with_apple": "name, email, user ID", "flutter_facebook_auth": "name, email, user ID", "geolocator": "location, if it is sent",
       "location": "location, if it is sent", "google_maps_flutter": "location, see Google's own disclosure", "image_picker": "photos, if uploaded",
       "file_picker": "files, if uploaded", "record": "audio, if uploaded", "flutter_contacts": "contacts, if sent"}
for d in sorted(deps & set(SDK)):
    print(f"data  {d}: {SDK[d]}")
FIELDS = {"name": r"['\"](full_?name|first_?name|name)['\"]", "email": r"['\"]email['\"]", "phone": r"['\"](phone|mobile)(_number)?['\"]",
          "address": r"['\"]address['\"]", "location": r"['\"](lat|latitude)['\"]", "national ID": r"['\"](national_?id|identity(_number)?|iqama\w*)['\"]",
          "bank account": r"['\"](iban|bank_account\w*)['\"]", "birth date": r"['\"](birth_?date|date_of_birth|dob)['\"]", "gender": r"['\"]gender['\"]",
          "health": r"['\"](blood_type|diagnosis|medical\w*|allerg\w*)['\"]"}
for n, r in FIELDS.items():
    hits = find(r, code)
    if hits:
        print(f"data  field '{n}': {hits[0]}" + (f" and {len(hits) - 1} more" if len(hits) > 1 else ""))

print(f"\nRESULT: {failed} FAIL. " + ("Fix them before sending the app." if failed else "Go through every CHECK by hand."))
sys.exit(1 if failed else 0)

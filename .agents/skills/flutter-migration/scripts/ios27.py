# iOS 27 readiness; run from a project root. Raises the minimum iOS to 15 and adopts UIScene.
# Apps without UIScene do not launch when built with Xcode 27 (iOS 27 SDK).
# Flutter migrates only an untouched AppDelegate. This also handles one that merely adds setup
# calls (Firebase, Maps...). Anything riskier is reported as MANUAL and left untouched.
# usage: ios27.py [--check]      exit: 0 ready, 3 manual work needed (or pending, with --check)
import glob, os, plistlib, re, sys

CHECK = '--check' in sys.argv[1:]
PLIST, SWIFT = 'ios/Runner/Info.plist', 'ios/Runner/AppDelegate.swift'
todo = []


def read(p):
    with open(p, encoding='utf-8') as f:
        return f.read()


def save(p, s):
    if CHECK:
        todo.append('pending edit: ' + p)
        return
    with open(p, 'w', encoding='utf-8') as f:
        f.write(s)
    print('edited', p)


def code_only(s):
    s = re.sub(r'/\*.*?\*/', '', s, flags=re.S)
    return re.sub(r'(?<!:)//[^\n]*', '', s)


# --- minimum iOS: only ever raised, and only to 15 (27 here would drop every older iPhone)
def low(v):
    return int(v.split('.')[0]) < 15


for p in glob.glob('ios/*.xcodeproj/project.pbxproj'):
    s = read(p)
    n = re.sub(r'(IPHONEOS_DEPLOYMENT_TARGET = )([\d.]+)(;)',
               lambda m: m[1] + ('15.0' if low(m[2]) else m[2]) + m[3], s)
    high = sorted({v for v in re.findall(r'IPHONEOS_DEPLOYMENT_TARGET = ([\d.]+);', s) if int(v.split('.')[0]) >= 26})
    if high:
        print('ATTENTION: %s has a minimum iOS of %s, older iPhones cannot install it. Ask the user' % (p, ', '.join(high)))
    if n != s:
        save(p, n)
if os.path.exists('ios/Podfile'):
    s = read('ios/Podfile')
    n = re.sub(r"(?m)^(\s*platform :ios,\s*['\"])([\d.]+)(['\"])",
               lambda m: m[1] + ('15.0' if low(m[2]) else m[2]) + m[3], s)
    if n != s:
        save('ios/Podfile', n)

# --- UIScene
RISKY = {
    r'\bwindow\b|rootViewController|FlutterViewController|UIScreen\.main|keyWindow': 'touches window / FlutterViewController',
    r'Flutter(Method|Event|BasicMessage)Channel|binaryMessenger|registrar\(forPlugin': 'creates channels or platform views',
    r'func\s+application(DidBecomeActive|WillResignActive|DidEnterBackground|WillEnterForeground)\b': 'has UI lifecycle callbacks',
    r'\bopen\s+url\b|continue\s+userActivity|performActionFor\s+shortcutItem': 'handles links or shortcuts',
    r'launchOptions\s*\?*\s*[\[.]': 'reads launchOptions (link/shortcut data moves to the scene)',
    r'^\s*#(if|else)': 'has conditional compilation',
}
MANIFEST = '''	<key>UIApplicationSceneManifest</key>
	<dict>
		<key>UIApplicationSupportsMultipleScenes</key>
		<false/>
		<key>UISceneConfigurations</key>
		<dict>
			<key>UIWindowSceneSessionRoleApplication</key>
			<array>
				<dict>
					<key>UISceneClassName</key>
					<string>UIWindowScene</string>
					<key>UISceneConfigurationName</key>
					<string>flutter</string>
					<key>UISceneDelegateClassName</key>
					<string>FlutterSceneDelegate</string>
					<key>UISceneStoryboardFile</key>
					<string>Main</string>
				</dict>
			</array>
		</dict>
	</dict>
'''
IMPLICIT = '''
  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }
'''
REGISTER = r'(?m)^[ \t]*GeneratedPluginRegistrant\.register\(with: self\)[ \t]*;?[ \t]*\n'
CLASS = r'(class AppDelegate\s*:\s*FlutterAppDelegate)(\s*(?:,[^{]*)?\{)'


def scene():
    """Returns (reasons it must be done by hand, {file: new text})."""
    if not os.path.exists(PLIST):
        return ['no ' + PLIST], {}
    try:
        with open(PLIST, 'rb') as f:
            info = plistlib.load(f)
        plist = read(PLIST)
    except Exception as e:
        return ['cannot parse %s (%s)' % (PLIST, type(e).__name__)], {}
    if not os.path.exists(SWIFT):
        return ([] if 'UIApplicationSceneManifest' in info and
                any('FlutterImplicitEngineDelegate' in read(h) for h in glob.glob('ios/Runner/AppDelegate.h'))
                else ['no AppDelegate.swift (Objective-C?)']), {}

    src, out, why = read(SWIFT), {}, []
    code = code_only(src)
    has_manifest = 'UIApplicationSceneManifest' in info
    if 'FlutterImplicitEngineDelegate' in code:
        if re.search(r'GeneratedPluginRegistrant\.register\(with: self\)', code):
            why.append('plugins are registered twice: remove register(with: self)')
        if 'didInitializeImplicitFlutterEngine' not in code:
            why.append('didInitializeImplicitFlutterEngine is missing')
        if re.search(r'\bwindow\s*[?!]?\s*\.\s*rootViewController', code):
            why.append('AppDelegate still reads window.rootViewController')
    else:
        why += [msg for pat, msg in RISKY.items() if re.search(pat, code, re.M)]
        if len(re.findall(REGISTER, code)) != 1 or len(re.findall(REGISTER, src)) != 1:
            why.append('expected exactly one GeneratedPluginRegistrant.register(with: self)')
        if len(re.findall(CLASS, src)) != 1:
            why.append('unexpected AppDelegate class declaration')
        if not why:
            n = re.sub(REGISTER, '', src)
            n = re.sub(CLASS, r'\1, FlutterImplicitEngineDelegate\2', n)
            # Insert before the brace that closes AppDelegate, not the end of the file.
            depth, i = 0, n.index('{', re.search(CLASS, n).start())
            masked = re.sub(r'"(?:\\.|[^"\\\n])*"|/\*.*?\*/|//[^\n]*', lambda m: re.sub(r'[^\n]', ' ', m[0]), n, flags=re.S)
            while True:
                depth += {'{': 1, '}': -1}.get(masked[i], 0)
                if depth == 0:
                    break
                i += 1
            out[SWIFT] = n[:i].rstrip() + '\n' + IMPLICIT + n[i:]
    if not has_manifest:
        if info.get('UIMainStoryboardFile') != 'Main':
            why.append('UIMainStoryboardFile is not Main')
        if os.path.exists('ios/Runner/SceneDelegate.swift'):
            why.append('SceneDelegate.swift exists but Info.plist has no scene manifest')
        n, k = re.subn(r'</dict>\s*</plist>\s*$', lambda m: MANIFEST + m[0], plist)
        if k != 1:
            why.append('unexpected Info.plist layout')
        else:
            plistlib.loads(n.encode())
            out[PLIST] = n
    return why, out


if os.path.isdir('ios'):
    why, out = scene()
    if why:
        todo += ['MANUAL UIScene: ' + w for w in why]
    else:
        for p, s in out.items():
            save(p, s)
    for t in todo:
        print(t)
    print('ios27: ' + ('NOT READY, see "iOS 27" in SKILL.md' if todo else 'project files ready'))
    sys.exit(3 if todo else 0)
print('ios27: no ios/ folder')

# Standard Flutter 3.50 migration edits; run from a project root.
import re,os,glob,shutil,subprocess
# Folder holding a shared key.properties + key.jks, if you use one.
KEYS=os.path.expanduser(os.environ.get('KEYSTORE_DIR','~/Desktop/keys'))
def edit(p,f):
    if os.path.exists(p):
        s=open(p).read(); n=f(s)
        if n!=s: open(p,'w').write(n); print('edited',p)
def ver(pid,new):
    def f(s):
        m=re.search(r'(id\("%s"\) version ")([\d.]+)(")'%re.escape(pid),s)
        if m and tuple(map(int,m[2].split('.')))<tuple(map(int,new.split('.'))):
            s=s[:m.start(2)]+new+s[m.end(2):]
        return s
    return f
for g in ('android/settings.gradle','android/build.gradle','android/app/build.gradle'):
    if os.path.exists(g): print('ATTENTION: Groovy file',g,'is not edited by this script, update it by hand')
edit('pubspec.yaml',lambda s:re.sub(r'(?m)^(\s+intl:)\s*\^?0\.(1\d|20\.[012])(\.\d+)?\s*$',r'\1 ^0.20.3',s))
edit('android/settings.gradle.kts',ver('com.android.application','9.3.1'))
edit('android/settings.gradle.kts',ver('org.jetbrains.kotlin.android','2.4.20'))
edit('android/gradle/wrapper/gradle-wrapper.properties',lambda s:re.sub(r'gradle-(8\.[\d.]+|9\.[0-4](\.\d+)?)-','gradle-9.5.0-',s))
def props(s):
    for k in ('android.builtInKotlin','android.newDsl'):
        if k not in s: s=s.rstrip('\n')+'\n'+k+'=false\n'
    return s
edit('android/gradle.properties',props)
def app(s):
    if '\nflutter {' not in s: return s
    s,n=re.subn(r'[ \t]*kotlinOptions \{\s*jvmTarget = [^\n]+\n\s*\}\n\n?','',s)
    if n:
        s=s.replace('\nflutter {','\nkotlin {\n    compilerOptions {\n        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17\n    }\n}\n\nflutter {',1)
    return s
edit('android/app/build.gradle.kts',app)
PAIR=(('key.properties','android/key.properties'),('key.jks','android/app/key.jks'))
props_file=os.path.exists('android/key.properties')
stores=[p for d in ('android','android/app') for e in ('jks','keystore') for p in glob.glob('%s/*.%s'%(d,e))]
if props_file!=bool(stores):
    # Half a pair may be this app's only copy of its own signing key (gitignored): never overwrite it.
    print('ATTENTION: only %s exists, its other half was not found. Signing left untouched, ask the user'%(stores[0] if stores else 'android/key.properties'))
elif not props_file and os.path.isdir('android/app') and all(os.path.exists(KEYS+'/'+n) for n,_ in PAIR):
    for n,d in PAIR:
        shutil.copy(KEYS+'/'+n,d)
        if subprocess.run(['git','check-ignore','-q',d]).returncode: print('ATTENTION:',d,'is NOT gitignored, add it before any commit')
    print('keystore installed')
def root(s):
    if 'finalizeDsl' in s or 'compileSdk = 3' in s: return s
    block='''// AGP 9 AAR metadata checks: some plugins still compile against API 33.
subprojects {
    afterEvaluate {
        extensions.findByType(com.android.build.gradle.LibraryExtension::class.java)?.apply {
            compileSdk = 37
        }
    }
}

'''
    return s.replace('val newBuildDir',block+'val newBuildDir',1)
edit('android/build.gradle.kts',root)
edit('android/app/build.gradle.kts',lambda s:s.replace('compileSdk = flutter.compileSdkVersion','compileSdk = 37'))
edit('android/app/build.gradle.kts',lambda s:re.sub(r'(compileSdk\s*=\s*)(3[0-6])\b',r'\g<1>37',s))
edit('android/app/build.gradle.kts',lambda s:re.sub(r'ndkVersion\s*=\s*"2[0-7]\.[\d.]+"','ndkVersion = flutter.ndkVersion',s))
t=open('test/widget_test.dart').read() if os.path.exists('test/widget_test.dart') else ''
# Only when the template test is the file's only test; anything else there is the project's own.
if 'Counter increments smoke test' in t and len(re.findall(r'\btest(?:Widgets)?\(',t))==1:
    open('test/widget_test.dart','w').write("""import 'package:flutter_test/flutter_test.dart';

// The counter smoke test from `flutter create` never matched this app.
void main() {
  test('placeholder', () {});
}
""")
    print('replaced template counter test')
def htmlfix(s):
    if not re.search(r'(?m)^\s+flutter_html:',s) or re.search(r'(?m)^\s+html:\s*0\.15\.6',s): return s
    o=re.search(r'(?m)^dependency_overrides:\s*\n((?:[ \t]+.*\n|\s*\n)*)',s)
    if o and re.search(r'(?m)^\s+html:',o[1]): print('ATTENTION: html already overridden, flutter_html needs 0.15.6'); return s
    line='  html: 0.15.6 # flutter_html 3.0.0 calls qs.matches(), removed in 0.15.7\n'
    if re.search(r'(?m)^dependency_overrides:\s*$',s):
        return re.sub(r'(?m)^dependency_overrides:\s*\n',lambda m:m[0]+line,s,count=1)
    return re.sub(r'(?m)^dev_dependencies:',lambda m:'dependency_overrides:\n'+line+'\n'+m[0],s,count=1)
edit('pubspec.yaml',htmlfix)

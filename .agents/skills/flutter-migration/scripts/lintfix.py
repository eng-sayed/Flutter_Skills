import sys
p='android/build.gradle.kts'
try: s=open(p).read()
except FileNotFoundError: sys.exit('lintfix: no '+p+', add the workaround by hand')
if 'lintVital' in s: sys.exit('lintfix: already applied, the failure is something else')
if 'val newBuildDir' not in s: sys.exit('lintfix: unexpected '+p+', add the workaround by hand')
s=s.replace('val newBuildDir','''// AGP 9.3.1's release-time `lintVital*` check crashes while analysing plugin
// sources and fails `assembleRelease`. Remove once AGP fixes it.
subprojects {
    tasks.configureEach {
        if (name.startsWith("lintVital")) {
            enabled = false
        }
    }
}

val newBuildDir''',1)
open(p,'w').write(s); print('edited',p)

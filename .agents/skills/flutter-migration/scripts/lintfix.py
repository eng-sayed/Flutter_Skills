p='android/build.gradle.kts'; s=open(p).read()
if 'lintVital' not in s:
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
    open(p,'w').write(s)

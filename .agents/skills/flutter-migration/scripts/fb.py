# Fetch missing Firebase config files listed in firebase.json (run from project root). Never overwrites.
import json,os,shutil,subprocess,sys
bad=0
if os.path.exists('firebase.json'):
    pl=json.load(open('firebase.json')).get('flutter',{}).get('platforms',{})
    for os_,kind,dflt in (('android','ANDROID','android/app/google-services.json'),('ios','IOS','ios/Runner/GoogleService-Info.plist')):
        c=pl.get(os_,{}).get('default')
        if not c: continue
        out=c.get('fileOutput',dflt)
        if os.path.exists(out): continue
        if not shutil.which('firebase'):
            print('firebase',os_,'FAILED: Firebase CLI not installed'); bad=1; continue
        r=subprocess.run(['firebase','apps:sdkconfig',kind,c['appId'],'--project',c['projectId'],'--out',out],capture_output=True,text=True)
        ok=r.returncode==0 and os.path.exists(out)
        print('firebase',os_,'ok' if ok else 'FAILED: '+((r.stderr or r.stdout).strip().splitlines() or ['no output'])[-1]); bad|=not ok
sys.exit(int(bad))

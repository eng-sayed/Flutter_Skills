# Fetch gitignored Firebase config files listed in firebase.json (run from project root).
import json,os,subprocess
if os.path.exists('firebase.json'):
    pl=json.load(open('firebase.json')).get('flutter',{}).get('platforms',{})
    for os_,kind,dflt in (('android','ANDROID','android/app/google-services.json'),('ios','IOS','ios/Runner/GoogleService-Info.plist')):
        c=pl.get(os_,{}).get('default')
        if c and not os.path.exists(c.get('fileOutput',dflt)):
            r=subprocess.run(['firebase','apps:sdkconfig',kind,c['appId'],'--project',c['projectId'],'--out',c.get('fileOutput',dflt)],capture_output=True,text=True)
            print('firebase',os_,'ok' if r.returncode==0 else 'FAILED')

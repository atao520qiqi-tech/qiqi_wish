"""Assemble signed release APKs with Android Build Tools 35. Run in a dedicated build directory."""
from pathlib import Path
import json, os, sys, zipfile, shutil, subprocess, tempfile, hashlib
here = Path(__file__).resolve().parent
target = Path(sys.argv[1]).resolve()
keys = Path(sys.argv[2]).resolve()
target.mkdir(parents=True,exist_ok=True)
build = Path.cwd()
bt = build/'android-15'
sdk = build/'platform/android-35/android.jar'
jdk = next(build.glob('jdk-17*/bin'))
clients = {
    'uniapp-qiqi': ('com.qiqi.wishboutique','QiqiWish'),
    'boyfriend-app': ('com.qiqi.wishguardian','WishGuardian'),
}
if len(sys.argv) > 3:
    role = sys.argv[3]
    clients = {role: clients[role]}

def run(*args):
    subprocess.run([str(i) for i in args],check=True)
with tempfile.TemporaryDirectory(dir=build) as temp:
    temp=Path(temp)
    classes=temp/'classes'
    dex=temp/'dex'
    dex.mkdir()
    run(jdk/'javac.exe','--release',8,'-encoding','UTF-8','-cp',sdk,'-d',classes,here/'MainActivity.java')
    run(jdk/'java.exe','-cp',bt/'lib/d8.jar','com.android.tools.r8.D8','--release','--min-api',24,'--lib',sdk,'--output',dex,*classes.rglob('*.class'))
    for name, (app, filename) in clients.items():
        src=here.parent/name
        www=build/'dist'/name
        assert (www/'index.html').is_file() and (www/'static').is_dir()
        assert all(f.name=='index.html' or f.name=='static' for f in www.iterdir()),list(www.iterdir())
        assert not any(f.suffix=='.map' for f in www.rglob('*'))
        info=json.loads((src/'manifest.json').read_text(encoding='utf-8'))
        v,code,title=info['versionName'],int(info['versionCode']),info['name']
        work=temp/name
        work.mkdir()
        for density, px in [('hdpi',72),('xhdpi',96),('xxhdpi',144),('xxxhdpi',192)]:
            icon=work/f'res/mipmap-{density}/ic_launcher.png'
            icon.parent.mkdir(parents=True)
            shutil.copyfile(src/f'unpackage/res/icons/{px}x{px}.png',icon)
        manifest=work/'AndroidManifest.xml'
        manifest.write_text(f'''<manifest xmlns:android="http://schemas.android.com/apk/res/android" package="{app}" android:versionCode="{code}" android:versionName="{v}">
    <uses-sdk android:minSdkVersion="24" android:targetSdkVersion="35"/>
    <uses-permission android:name="android.permission.INTERNET" />
    <application android:label="{title}" android:icon="@mipmap/ic_launcher" android:allowBackup="false"
        android:usesCleartextTraffic="false" android:enableOnBackInvokedCallback="false"
        android:theme="@android:style/Theme.Material.Light.NoActionBar">
        <activity android:name="me.zhongtao.wish.MainActivity" android:exported="true"
            android:launchMode="singleTop" android:windowSoftInputMode="adjustResize"
            android:configChanges="orientation|screenSize|smallestScreenSize|keyboardHidden|keyboard|uiMode">
            <intent-filter>
                <action android:name="android.intent.action.MAIN"/>
                <category android:name="android.intent.category.LAUNCHER"/>
            </intent-filter>
        </activity>
    </application>
</manifest>
''', encoding='utf-8')
        res=work/'res.zip'
        apk=work/'unsigned.apk'
        aligned=work/'aligned.apk'
        final=work/'final.apk'
        run(bt/'aapt2.exe','compile','--dir',work/'res','-o',res)
        run(bt/'aapt2.exe','link','--manifest',manifest,'-I',sdk,'-A',www,'-o',apk,res)
        linked=work/'resources.apk'
        apk.rename(linked)
        with zipfile.ZipFile(linked) as source, zipfile.ZipFile(apk,'w') as z:
            for item in source.infolist():
                z.writestr(item.filename, source.read(item), compress_type=item.compress_type)
            z.write(dex/'classes.dex','classes.dex',compress_type=zipfile.ZIP_DEFLATED)
        run(bt/'zipalign.exe','-f',4,apk,aligned)
        sign=[jdk/'java.exe','-jar',bt/'lib/apksigner.jar']
        run(*sign,'sign','--ks',keys/'release.p12','--ks-key-alias','wish','--ks-pass','file:'+str(keys/'release.pass'),
            '--v1-signing-enabled','true','--v2-signing-enabled','true','--v3-signing-enabled','true',
            '--v4-signing-enabled','false','--out',final,aligned)
        run(*sign,'verify','--verbose',final)
        run(bt/'zipalign.exe','-c',4,final)
        with zipfile.ZipFile(final) as z:
            assert z.testzip() is None
            for file in www.rglob('*'):
                if file.is_file():
                    assert z.read('assets/'+file.relative_to(www).as_posix())==file.read_bytes(),file
        result=target/f'{filename}-{v}.apk'
        shutil.copyfile(final,result)
        print(result.name,hashlib.sha256(result.read_bytes()).hexdigest())

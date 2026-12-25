from pathlib import Path
import subprocess,shutil,tempfile,plistlib
root=Path(__file__).resolve().parent
with tempfile.TemporaryDirectory() as t:
 d=Path(t)/'jelajah_sambas'
 subprocess.run([shutil.which('flutter') or 'flutter','create','--no-pub','--platforms=android,ios',str(d)],check=True)
 for platform in ['android','ios']:
  if not (root/platform).exists():shutil.copytree(d/platform,root/platform)
p=root/'android/app/src/main/AndroidManifest.xml'
s=p.read_text()
if 'android.permission.INTERNET' not in s:s=s.replace('<application','<uses-permission android:name="android.permission.INTERNET"/>\n    <application',1)
if 'android:networkSecurityConfig' not in s:s=s.replace('<application','<application android:networkSecurityConfig="@xml/sambas_network"',1)
p.write_text(s)
p=p.parent/'res/xml/sambas_network.xml'
p.parent.mkdir(parents=True,exist_ok=True)
p.write_text('<network-security-config><domain-config cleartextTrafficPermitted="true"><domain>127.0.0.1</domain></domain-config></network-security-config>')
p=root/'ios/Runner/Info.plist'
data=plistlib.loads(p.read_bytes())
data.setdefault('NSAppTransportSecurity',{})['NSAllowsLocalNetworking']=True
p.write_bytes(plistlib.dumps(data))
subprocess.run([shutil.which('flutter') or 'flutter','pub','get'],cwd=root,check=True)

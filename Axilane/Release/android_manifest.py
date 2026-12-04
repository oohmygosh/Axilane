import hashlib
from next_version import build_code
import json
import sys
import subprocess
from pathlib import Path
version, name = sys.argv[1:]
apk = Path(name)
root=Path(__file__).resolve().parents[2]
subprocess.run([sys.executable,str(root/"Tools/verify_android_apk.py"),str(apk),version],check=True,stdout=sys.stderr)
identity=json.loads((root/"Axilane/Identity/app-identity.json").read_text())["applicationId"]
print(json.dumps(dict(applicationId=identity, releaseTag='android-v'+version, versionName=version, versionCode=build_code(version), minSdk=26, apkName=apk.name, sha256=hashlib.sha256(apk.read_bytes()).hexdigest(), size=apk.stat().st_size, notes="Axilane Android "+version), ensure_ascii=False, indent=2))

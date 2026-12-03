import hashlib
import json
import sys
from pathlib import Path
version, name = sys.argv[1:]
apk = Path(name)
print(json.dumps(dict(versionName=version, versionCode=int(version.rsplit(".",1)[1]), minSdk=26, apkName=apk.name, sha256=hashlib.sha256(apk.read_bytes()).hexdigest(), size=apk.stat().st_size, notes="Axilane Android "+version), ensure_ascii=False, indent=2))

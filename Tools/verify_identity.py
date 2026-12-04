#!/usr/bin/env python3
import json, plistlib, re
from pathlib import Path
root=Path(__file__).resolve().parents[1]
spec=json.loads((root/"Axilane/Identity/app-identity.json").read_text())
ident=spec["applicationId"]
assert ident=="com.hanlinlin.axilane"
project=(root/"Axilane.xcodeproj/project.pbxproj").read_text()
ids=re.findall(r'(?<![A-Z0-9_])PRODUCT_BUNDLE_IDENTIFIER = "([^"]+)"',project)
assert sorted(ids)==sorted([ident,ident,ident+spec["widgetSuffix"],ident+spec["widgetSuffix"]]),ids
info=plistlib.loads((root/"App/Info.plist").read_bytes())
assert info["CFBundleURLTypes"][0]["CFBundleURLName"]==ident
assert info["CFBundleURLTypes"][0]["CFBundleURLSchemes"]==[spec["urlScheme"]]
gradle=(root/"android/app/build.gradle.kts").read_text()
assert 'namespace = axilaneId' in gradle and 'applicationId = axilaneId' in gradle
for p in (root/"android/app/src").rglob("*"):
    if p.suffix not in (".kt",".java"):continue
    text=p.read_text()
    assert "com.example.carwithin" not in text and "com.xmz28.carwithin" not in text,str(p)
    assert "/com/example/carwithin/" not in p.as_posix(),str(p)
    if "/com/hanlinlin/axilane/" in p.as_posix():
        assert re.search(r"(?m)^package "+re.escape(ident)+r"(?:[.;\s]|$)",text),str(p)
print("Axilane developer identity verified:",ident)

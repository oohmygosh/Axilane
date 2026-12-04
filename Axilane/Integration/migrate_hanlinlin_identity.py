#!/usr/bin/env python3
"""One-time reviewed product identity and version migration; do not modify mirror."""
import json, os, re, hashlib, subprocess, plistlib
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
os.chdir(ROOT)
def run(*args): return subprocess.check_output(args)
def require(ok,msg):
    if not ok: raise SystemExit(msg)
def read(p): return Path(p).read_text(encoding="utf-8")
def write(p,s):
    p=Path(p);p.parent.mkdir(parents=True,exist_ok=True);p.write_text(s,encoding="utf-8");changed.add(str(p))
def rep(s,a,b):
    require(a in s,"Missing reviewed anchor: "+a[:100])
    return s.replace(a,b)
def edit(p,fn): write(p,fn(read(p)))
def digest(p): return hashlib.sha256(Path(p).read_bytes()).hexdigest()
changed=set(); moved={}
base=run("git","rev-parse","HEAD").decode().strip()
mirror=run("git","rev-parse","HEAD:Upstream/CarWithin").decode().strip()
subprocess.run(["python3","Tools/verify_axilane.py"],check=True)
manifest=json.loads(read("Tools/axilane-protected.json"))
identity="com.hanlinlin.axilane"
identity_path="Axilane/Identity/app-identity.json"
version_path="Axilane/Release/version-baselines.json"
write(identity_path,json.dumps(dict(developer="hanlinlin",product="Axilane",applicationId=identity,widgetSuffix=".ProjectionWidget",urlScheme="axilane"),indent=2)+"\n")
versions={p:run("python3","Axilane/Release/next_version.py",p).decode().strip() for p in ("ios","android")}
# Record the highest already allocated version, not an unissued next version.
versions={p:v.rsplit(".",1)[0]+"."+str(int(v.rsplit(".",1)[1])-1) for p,v in versions.items()}
write(version_path,json.dumps(versions,indent=2)+"\n")
edit("Axilane/Release/next_version.py",lambda s:rep(rep(rep(rep(s,"import subprocess","import subprocess\nimport json\nfrom pathlib import Path"),"def next_version(platform, tags, baseline=\"1.0.0.1\"):","def next_version(platform, tags, baseline=\"1.0.0.1\", current=False):"),"return f\"{a}.{b}.{c}.{d+1}\"","return f\"{a}.{b}.{c}.{d if current else d+1}\""),'p.add_argument("--baseline", default="1.0.0.1")','p.add_argument("--baseline")\n    p.add_argument("--current", action="store_true")').replace('print(next_version(a.platform, tags, a.baseline))','baseline = a.baseline or json.loads((Path(__file__).with_name("version-baselines.json")).read_text())[a.platform]\n    print(next_version(a.platform, tags, baseline, current=a.current))'))
edit("Axilane/Release/test_next_version.py",lambda s:rep(s,"    def test_unrelated_tags(self):",'    def test_current(self):\n        self.assertEqual(next_version("ios",["ios-v1.0.0.2"],current=True),"1.0.0.2")\n        self.assertEqual(next_version("android",[],baseline="1.0.0.2",current=True),"1.0.0.2")\n    def test_unrelated_tags(self):'))
# Android source paths and package declarations. Protocol/vendor identifiers outside this exact namespace remain untouched.
files=run("git","ls-files","-z","android/app/src").decode().split("\0")
for p in filter(None,files):
    if "/com/example/carwithin/" not in p: continue
    require(Path(p).suffix in (".kt",".java"),"Unexpected package file: "+p)
    dest=p.replace("/com/example/carwithin/","/com/hanlinlin/axilane/")
    s=read(p).replace("com.example.carwithin",identity)
    write(dest,s);Path(p).unlink();moved[p]=dest
# Active build paths may be referenced by helpers; historical one-off integration scripts are retained unchanged.
for prefix in ("Tools","Axilane/Branding","Axilane/Features","Axilane/Release",".github/workflows","android"):
    for p in run("git","ls-files","-z",prefix).decode().split("\0"):
        if not p or p in moved or p=="Tools/axilane-protected.json" or not Path(p).is_file(): continue
        if p in ("Tools/auto_sync_release.py",): continue # retired historical synchronizer
        if Path(p).suffix not in (".py",".sh",".kt",".java",".kts",".xml",".txt",".yml",".yaml",".md",".swift",".properties"):continue
        s=read(p)
        n=s.replace("com.example.carwithin",identity).replace("com/example/carwithin","com/hanlinlin/axilane")
        if p!="android/app/build.gradle.kts": n=n.replace("com.xmz28.carwithin",identity)
        if n!=s:write(p,n)
edit("android/app/build.gradle.kts",lambda s:rep(rep(rep(rep(s,"android {\n",'''val axilaneIdentity = groovy.json.JsonSlurper().parse(rootProject.file("../Axilane/Identity/app-identity.json")) as Map<*, *>
val axilaneVersions = groovy.json.JsonSlurper().parse(rootProject.file("../Axilane/Release/version-baselines.json")) as Map<*, *>
val axilaneId = axilaneIdentity["applicationId"] as String
val axilaneVersion = providers.gradleProperty("axilaneVersion").orElse(axilaneVersions["android"] as String).get()
require(Regex("[0-9]+(?:\\.[0-9]+){2}\\.[1-9][0-9]*").matches(axilaneVersion))
val axilaneBuild = axilaneVersion.substringAfterLast('.').toInt()
require(providers.gradleProperty("axilaneBuild").orElse(axilaneBuild.toString()).get().toInt() == axilaneBuild)

android {
'''),'namespace = "com.hanlinlin.axilane"',"namespace = axilaneId"),'applicationId = "com.xmz28.carwithin"',"applicationId = axilaneId"),'versionCode = providers.gradleProperty("axilaneBuild").orElse("1").get().toInt()\n        versionName = providers.gradleProperty("axilaneVersion").orElse("1.0.0.1").get()',"versionCode = axilaneBuild\n        versionName = axilaneVersion"))
# Canonical iOS default, only explicit local signing override; never inherit stale generated bundle identifiers.
edit("Tools/generate_project.py",lambda s:rep(rep(rep(rep(s,"root = pathlib.Path(__file__).resolve().parents[1]","root = pathlib.Path(__file__).resolve().parents[1]\nidentity = json.loads((root / 'Axilane/Identity/app-identity.json').read_text())"),"'PRODUCT_BUNDLE_IDENTIFIER':'com.hanlinlin.carwithin.dev'","'PRODUCT_BUNDLE_IDENTIFIER':identity['applicationId']"),"value = os.environ.get(environment, local_settings.get(name, {}).get(key, settings.get(key)))","value = os.environ.get(environment, settings.get(key) if key == 'PRODUCT_BUNDLE_IDENTIFIER' else local_settings.get(name, {}).get(key, settings.get(key)))"),"app_id = os.environ.get('TDS_BUNDLE_IDENTIFIER', local_settings.get(name, {}).get('PRODUCT_BUNDLE_IDENTIFIER', common['PRODUCT_BUNDLE_IDENTIFIER']))","app_id = os.environ.get('TDS_BUNDLE_IDENTIFIER', common['PRODUCT_BUNDLE_IDENTIFIER'])").replace("app_id + '.ProjectionWidget'","app_id + identity['widgetSuffix']"))
edit("Axilane.xcodeproj/project.pbxproj",lambda s:rep(s,"com.hanlinlin.carwithin.dev",identity))
edit("App/Info.plist",lambda s:rep(s,"com.axilane.app",identity))
subprocess.run(["python3","Axilane/Release/prepare_ios_version.py",versions["ios"]],check=True)
changed.update(("App/Info.plist","CHANGELOG.md"))
# Reflect baseline version in checked-in widget settings; generator remains authoritative.
def widget_version(s):
    short,build=versions["ios"].rsplit(".",1)
    lines=s.splitlines(keepends=True)
    for i,l in enumerate(lines):
        if 'PRODUCT_NAME = "ProjectionWidget"' in l:
            l=re.sub(r'MARKETING_VERSION = "[^"]+"',f'MARKETING_VERSION = "{short}"',l)
            l=re.sub(r'CURRENT_PROJECT_VERSION = "[^"]+"',f'CURRENT_PROJECT_VERSION = "{build}"',l)
            lines[i]=l
    return "".join(lines)
edit("Axilane.xcodeproj/project.pbxproj",widget_version)
# Read actual installed metadata in every iOS version label; reconstruct four-part fallback from native fields.
svc="Axilane/Release/AppReleaseService.swift"
edit(svc,lambda s:rep(s,"struct AppRelease: Decodable, Identifiable, Sendable {",'''enum AxilaneAppVersion {
    static func installed(info: [String: Any] = Bundle.main.infoDictionary ?? [:]) -> String {
        let short = info["CFBundleShortVersionString"] as? String ?? ""
        let build = info["CFBundleVersion"] as? String ?? ""
        let native = short + "." + build
        if short.split(separator: ".").count == 3, native.split(separator: ".").count == 4,
           ReleaseVersion(native) != nil, let n = Int(build), n > 0 {
            return native
        }
        if let release = info["CWReleaseVersion"] as? String, release.split(separator: ".").count == 4,
           ReleaseVersion(release) != nil { return release }
        return "—"
    }
}

struct AppRelease: Decodable, Identifiable, Sendable {'''))
edit("App/ReceiverViewController.swift",lambda s:rep(rep(s,'Bundle.main.object(forInfoDictionaryKey: "CWReleaseVersion") as? String\n            ?? Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"',"AxilaneAppVersion.installed()"),'info["CWReleaseVersion"] as? String ?? info["CFBundleShortVersionString"] as? String ?? "-"',"AxilaneAppVersion.installed(info: info)"))
edit("Tools/UpdateSmoke.swift",lambda s:rep(s,"        let base = ",'''        assert(AxilaneAppVersion.installed(info: ["CWReleaseVersion": "1.0.0.0", "CFBundleShortVersionString": "1.0.0", "CFBundleVersion": "3"]) == "1.0.0.3")
        assert(AxilaneAppVersion.installed(info: ["CFBundleShortVersionString": "1.0.0", "CFBundleVersion": "2"]) == "1.0.0.2")
        let base = '''))
# Local and CI builds share tag-derived versions. Explicit candidate versions take precedence.
edit("build_ipa.sh",lambda s:rep(s,'release_version="$(python3 Tools/check_release.py)"','''source_version="$(python3 Tools/check_release.py)"
release_version="$\{AXILANE_BUILD_VERSION:-$(python3 Axilane/Release/next_version.py ios --current --baseline "$source_version")}"
if [[ "$release_version" != "$source_version" ]]; then
    python3 Axilane/Release/prepare_ios_version.py "$release_version"
fi
release_version="$(python3 Tools/check_release.py)"'''.replace("$\\{","\u0024{")))
edit("Tools/build_android.sh",lambda s:rep(s,'version="$\{1:-1.0.0.1}"'.replace("$\\{","\u0024{"),'version="$\{1:-$(python3 Axilane/Release/next_version.py android --current)}"'.replace("$\\{","\u0024{")))
# Verify real APK badging for every build, including release, not filenames alone.
write("Tools/verify_android_apk.py",'''#!/usr/bin/env python3
import json, os, re, subprocess, sys
from pathlib import Path
root=Path(__file__).resolve().parents[1]
identity=json.loads((root/"Axilane/Identity/app-identity.json").read_text())["applicationId"]
apk,version=sys.argv[1:]
sdk=os.environ.get("ANDROID_HOME") or os.environ.get("ANDROID_SDK_ROOT")
if not sdk: raise SystemExit("Android SDK required for package verification")
tool=Path(sdk)/"build-tools/37.0.0"/("aapt2.exe" if os.name=="nt" else "aapt2")
badging=subprocess.check_output([str(tool),"dump","badging",apk],text=True)
line=next((l for l in badging.splitlines() if l.startswith("package:")),"")
fields=dict(re.findall(r"(name|versionName|versionCode)='([^']*)'",line))
expected=dict(name=identity,versionName=version,versionCode=version.rsplit(".",1)[1])
if fields!=expected: raise SystemExit(f"APK metadata mismatch: {fields} != {expected}")
print("Verified APK identity and version:",identity,version)
''')
edit("Tools/build_android.sh",lambda s:s+'python3 Tools/verify_android_apk.py "build/Axilane-Android-$version.apk" "$version"\n')
# Verify IPA bundle identity plus widget metadata. Public builds always canonical.
edit("build_ipa.sh",lambda s:rep(s,"python3 Tools/generate_project.py\n",'''if [[ "$mode" == --public ]]; then
    unset TDS_BUNDLE_IDENTIFIER
fi
python3 Tools/generate_project.py
'''))
edit("Tools/check_release.py",lambda s:rep(rep(s,"import argparse","import argparse\nimport json\nimport os"),"        if any(built.get(k) != info[k] for k in KEYS):",'''        identity = json.loads((ROOT / "Axilane/Identity/app-identity.json").read_text())
        expected = os.environ.get("TDS_BUNDLE_IDENTIFIER", identity["applicationId"])
        if built.get("CFBundleIdentifier") != expected:
            parser.error("Built application identity does not match configured bundle ID")
        if any(built.get(k) != info[k] for k in KEYS):'''))
edit("build_ipa.sh",lambda s:rep(s,'python3 Tools/check_release.py --built-plist "$app/Info.plist" >/dev/null','''python3 Tools/check_release.py --built-plist "$app/Info.plist" >/dev/null
python3 -c 'import plistlib,sys; from pathlib import Path; p=Path(sys.argv[1]); a=plistlib.loads((p/"Info.plist").read_bytes()); w=plistlib.loads((p/"PlugIns/ProjectionWidget.appex/Info.plist").read_bytes()); assert w["CFBundleIdentifier"] == a["CFBundleIdentifier"] + ".ProjectionWidget"; assert all(w[k] == a[k] for k in ("CFBundleVersion","CFBundleShortVersionString"))' "$app"'''))
edit("Tools/make_ios_update.py",lambda s:rep(rep(s,'    if info.get("CFBundleName") != "Axilane":','''    identity = json.loads((Path(__file__).resolve().parents[1] / "Axilane/Identity/app-identity.json").read_text())["applicationId"]
    if info.get("CFBundleIdentifier") != identity:
        parser.error("IPA bundle identifier does not match Axilane")
    if info.get("CFBundleName") != "Axilane":'''),'platform="ios", version=version,','platform="ios", bundleIdentifier=identity, version=version,'))
edit("Axilane/Release/android_manifest.py",lambda s:rep(rep(s,"import sys","import sys\nimport subprocess"),"apk = Path(name)",'''apk = Path(name)
root=Path(__file__).resolve().parents[2]
subprocess.run([sys.executable,str(root/"Tools/verify_android_apk.py"),str(apk),version],check=True,stdout=sys.stderr)
identity=json.loads((root/"Axilane/Identity/app-identity.json").read_text())["applicationId"]''').replace("dict(versionName=version,","dict(applicationId=identity, releaseTag='android-v'+version, versionName=version,"))
# The old update metadata lacks a package identity, so new installations must reject old packages.
edit(svc,lambda s:rep(rep(s,"    var notesEn: String? = nil","    var notesEn: String? = nil\n    var bundleIdentifier: String? = nil"),'guard schemaVersion == 1, product == "Axilane", platform == "ios",','guard schemaVersion == 1, product == "Axilane", platform == "ios", bundleIdentifier == "com.hanlinlin.axilane",'))
edit("Tools/UpdateSmoke.swift",lambda s:rep(rep(s,'"platform": "ios",\n            "version":','"platform": "ios", "bundleIdentifier": "com.hanlinlin.axilane",\n            "version":'),'        manifest["product"] = "OtherApp"','''        manifest["bundleIdentifier"] = "com.other.app"
        try publish()
        do { _ = try await service.latest(); fatalError("Foreign bundle identity accepted") }
        catch ReleaseError.invalid {}
        manifest["bundleIdentifier"] = "com.hanlinlin.axilane"
        manifest["product"] = "OtherApp"'''))
android_updates="android/app/src/main/java/com/hanlinlin/axilane/AndroidUpdates.kt"
edit(android_updates,lambda s:rep(s,'        val version = json.getString("versionName")','''        check(json.optString("applicationId") == BuildConfig.APPLICATION_ID) { "更新包应用标识不一致，请使用新标识版本" }
        val version = json.getString("versionName")'''))
# CI explicitly allocates a candidate version from each platform's tag history without creating tags.
wf=".github/workflows/build-ios.yml"
def ci(s):
    s=s.replace("          persist-credentials: false","          persist-credentials: false\n          fetch-depth: 0")
    s=rep(s,"          bash build_ipa.sh --public",'''          version=$(python3 Axilane/Release/next_version.py ios)
          AXILANE_BUILD_VERSION="$version" bash build_ipa.sh --public
          test -f "build/Axilane-$version-unsigned.ipa"''')
    s=rep(s,"        run: bash Tools/build_android.sh",'''        run: |
          version=$(python3 Axilane/Release/next_version.py android)
          bash Tools/build_android.sh "$version"''')
    s=rep(s,'          "$ANDROID_HOME/build-tools/37.0.0/aapt2" dump badging build/Axilane-Android-*.apk | grep -F "versionName=\'1.0.0.1\'"','          version=$(python3 Axilane/Release/next_version.py android)\n          python3 Tools/verify_android_apk.py "build/Axilane-Android-$version.apk" "$version"')
    return s
edit(wf,ci)
# Release checks fail if selected files/manifest/version disagree; include only explicit platform artifacts.
release=".github/workflows/release-platforms.yml"
def rel(s):
    s=rep(s,'          bash build_ipa.sh --public','          AXILANE_BUILD_VERSION="$version" bash build_ipa.sh --public')
    s=rep(s,"            gh api --method POST",'''            case "$tag" in
              ios-v*) version=\${tag#ios-v}; manifest="$dir/ios-update.json"; package="$dir/Axilane-$version-unsigned.ipa" ;;
              android-v*) version=\${tag#android-v}; manifest="$dir/android-update.json"; package="$dir/Axilane-Android-$version.apk" ;;
            esac
            test -s "$manifest" && test -s "$package"
            python3 - "$manifest" "$package" "$tag" <<'PY'
          import hashlib,json,sys
          from pathlib import Path
          m,p,tag=sys.argv[1:]; data=json.loads(Path(m).read_text()); package=Path(p)
          assert data["releaseTag"] == tag
          assert data.get("ipaName",data.get("apkName")) == package.name
          assert data["size"] == package.stat().st_size
          assert data["sha256"] == hashlib.sha256(package.read_bytes()).hexdigest()
          assert data.get("bundleIdentifier",data.get("applicationId")) == "com.hanlinlin.axilane"
          PY
            gh api --method POST'''.replace("\\\u0024{","\u0024{"))
    return rep(s,'gh release create "$tag" "$dir"/*.json "$dir"/*.ipa "$dir"/*.apk','gh release create "$tag" "$manifest" "$package"')
edit(release,rel)
# Static identity guard: prevent silent reintroduction of active legacy package paths.
write("Tools/verify_identity.py",'''#!/usr/bin/env python3
import json, plistlib, re
from pathlib import Path
root=Path(__file__).resolve().parents[1]
spec=json.loads((root/"Axilane/Identity/app-identity.json").read_text())
ident=spec["applicationId"]
assert ident=="com.hanlinlin.axilane"
project=(root/"Axilane.xcodeproj/project.pbxproj").read_text()
ids=re.findall(r'PRODUCT_BUNDLE_IDENTIFIER = "([^"]+)"',project)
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
    assert re.search(r"(?m)^package "+re.escape(ident)+r"(?:[.;\\s]|$)",text),str(p)
print("Axilane developer identity verified:",ident)
''')
edit("Tools/verify_axilane.py",lambda s:rep(rep(s,"import hashlib, json, plistlib, sys, re","import hashlib, json, plistlib, sys, re, subprocess"),"print(f'{len(manifest)} protected files verified')","subprocess.run([sys.executable, str(root/'Tools/verify_identity.py')], check=True)\nprint(f'{len(manifest)} protected files verified')"))
edit("Tools/axilane-brand-paths.txt",lambda s:s+"Axilane/Identity\nAxilane/Release/version-baselines.json\nTools/verify_identity.py\nTools/verify_android_apk.py\n")
edit("SOURCE-BUILD.md",lambda s:re.sub(r"Public unsigned builds must specify PRODUCT_BUNDLE_IDENTIFIER=.*?App/Info.plist remains the sole version source\\.","Public unsigned builds use com.hanlinlin.axilane and com.hanlinlin.axilane.ProjectionWidget.",s).replace("生成脚本保留本地选择","生成脚本保留本地开发团队，应用标识仅允许显式环境变量覆盖")+"\n\n## Axilane identity and versions\n\nOfficial iOS and Android identity: com.hanlinlin.axilane. A new identity is a separate installation, not an in-place update of old packages. Local build scripts read the current platform tag or recorded baseline; CI builds the next candidate version without allocating a tag. Official releases use the allocated platform version for package metadata, filename, display and update manifest. Upstream snapshots and historical migration records remain unchanged.\n")
# Update only changed authorized hashes; preserve all other hashes exactly.
for old,new in moved.items():
    if old in manifest:
        del manifest[old];manifest[new]=digest(new)
for p in changed:
    if p in manifest:manifest[p]=digest(p)
for p in (identity_path,version_path,"Tools/verify_identity.py","Tools/verify_android_apk.py"):
    manifest[p]=digest(p)
write("Tools/axilane-protected.json",json.dumps(manifest,indent=2,sort_keys=True)+"\n")
require(run("git","rev-parse","HEAD:Upstream/CarWithin").decode().strip()==mirror,"Mirror changed")
subprocess.run(["python3","Tools/verify_axilane.py"],check=True)
subprocess.run(["python3","Axilane/Branding/generate_tokens.py","--check"],check=True)
subprocess.run(["python3","Axilane/Release/test_next_version.py"],check=True)
subprocess.run(["python3","Tools/check_release.py"],check=True)
print("Migrated",len(moved),"Android source paths; protected",len(manifest),"; allocated versions",versions)

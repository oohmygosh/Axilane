#!/usr/bin/env python3
"""Prepare an iOS candidate from the pinned mirror without discarding local edits."""
import hashlib
import json
import plistlib
import subprocess
import sys
from pathlib import Path
from overlay import merge_content

ROOT = Path(__file__).resolve().parents[2]
MIRROR = ROOT / "Upstream/CarWithin"
PREFIX = "Upstream/CarWithin/"
BASE = "e7bfd8da0f033ccdcee94e563b6dfc030734f8ed"
TARGET = "65c7096f8605b5b5042aa7e0bbfc79676fad5350"
MANIFEST = ROOT / "Tools/axilane-protected.json"
REPORT = ROOT / "build/ios-integration-report.json"
def git(*args):
    return subprocess.check_output(["git", *args], cwd=ROOT)
def require(condition, message):
    if not condition:
        raise ValueError(message)
def replace(data, old, new):
    require(old in data, "Missing adaptation anchor: " + old[:120])
    return data.replace(old, new, 1)
def read(p):
    return (ROOT/p).read_text(encoding="utf-8")
def incoming(p):
    return (MIRROR/p).read_text(encoding="utf-8")
def previous(p):
    try:
        return git("show", BASE+":"+PREFIX+p)
    except subprocess.CalledProcessError:
        return None

require(json.loads((ROOT/"Upstream/revision.json").read_text())["commit"] == TARGET, "Incorrect mirror")
subprocess.run(["python3","Tools/verify_axilane.py"],cwd=ROOT,check=True)
manifest = json.loads(MANIFEST.read_text())
planned, conflicts, deferred = {}, {}, []
paths = git("diff","--no-renames","--name-only","-z",BASE,"HEAD","--",PREFIX).decode().split("\0")
special = {"App/AppDelegate.swift","App/Info.plist","Tools/generate_project.py"}
for source in paths:
    if not source:
        continue
    p=source.removeprefix(PREFIX)
    if not (p.startswith(("App/","ProjectionWidget/","Tools/"))):
        continue
    if p in special:
        continue
    if p.startswith("App/Support/") or p=="App/SupporterDirectory.swift":
        deferred.append(p)
        continue
    if p.startswith("Tools/") and not (p.endswith("Smoke.swift") or p.startswith("Tools/test_")):
        deferred.append(p)
        continue
    try:
        base=previous(p)
        dest=ROOT/p
        local=dest.read_bytes() if dest.is_file() else None
        remote=(MIRROR/p).read_bytes()
        if local==base:
            candidate=remote
        elif remote==base or local==remote:
            candidate=local
        elif base is None or local is None:
            raise ValueError("New file collides with an independent product path")
        else:
            candidate=merge_content(p,base,local,remote)
        if p=="App/ReceiverViewController.swift":
            s=candidate.decode()
            s=replace(s,'url.scheme?.lowercased() == "carwithin"','url.scheme?.lowercased() == "axilane"')
            s=s.replace("打开 CarWithin","打开 Axilane")
            candidate=s.encode()
        if p=="ProjectionWidget/Info.plist":
            info=plistlib.loads(candidate)
            info["CFBundleDisplayName"]="Axilane"
            candidate=plistlib.dumps(info,sort_keys=False)
        if candidate!=local:
            planned[p]=candidate
    except Exception as exc:
        conflicts[p]=str(exc)

# Preserve startup and native appearance. Add only the scene URL routing and AppIntent.
try:
    p="App/AppDelegate.swift"
    s=read(p)
    u=incoming(p)
    intent=u[u.index("#if !targetEnvironment(macCatalyst)"):u.index("@main")]
    intent=intent.replace("OpenCarWithinIntent","OpenAxilaneIntent").replace("打开 CarWithin","打开 Axilane")
    s=replace(s,"import UIKit\n","import UIKit\n"+intent)
    s=replace(s,"    var window: UIWindow?","    var window: UIWindow?\n    private weak var receiverController: ReceiverViewController?")
    s=replace(s,"        let navigation = UINavigationController(rootViewController: ReceiverViewController())","        let controller = ReceiverViewController()\n        receiverController = controller\n        let navigation = UINavigationController(rootViewController: controller)")
    s=replace(s,"        self.window = window\n    }","        self.window = window\n        if let url = connectionOptions.urlContexts.first?.url { controller.handleProjectionURL(url) }\n    }\n\n    func scene(_ scene: UIScene, openURLContexts contexts: Set<UIOpenURLContext>) {\n        if let url = contexts.first?.url { receiverController?.handleProjectionURL(url) }\n    }")
    planned[p]=s.encode()
except Exception as exc:
    conflicts[p]=str(exc)
try:
    p="App/Info.plist"
    info=plistlib.loads((ROOT/p).read_bytes())
    u=plistlib.loads((MIRROR/p).read_bytes())
    info["NSSupportsLiveActivities"]=u["NSSupportsLiveActivities"]
    info["CFBundleURLTypes"]=[{"CFBundleTypeRole":"Editor","CFBundleURLName":"com.axilane.app","CFBundleURLSchemes":["axilane"]}]
    planned[p]=plistlib.dumps(info,sort_keys=False)
except Exception as exc:
    conflicts[p]=str(exc)

# Transplant only widget-target definitions into the existing Axilane generator.
# The application's existing bundle ID, signing options, and asset catalog stay intact.
try:
    p="Tools/generate_project.py"
    s=read(p)
    u=incoming(p)
    block=u[u.index("widget_product = add("):u.index("add('group',")]
    s=replace(s,"products = add('products', f'isa = PBXGroup; name = Products; children = ({product},); sourceTree = \"<group>\";')\n",block)
    configs=u[u.index("with (root / 'App/Info.plist').open('rb')"):u.index("add('target',")]
    s=replace(s,"add('target',",configs+"add('target',")
    s=replace(s,'{uid("resources")},); buildRules = (); dependencies = ();','{uid("resources")},{uid("embed-extensions")},); buildRules = (); dependencies = ({uid("widget-dependency")},);')
    s=replace(s,'targets = ({uid("target")},);','targets = ({uid("target")},{uid("widget-target")},);')
    planned[p]=s.encode()
except Exception as exc:
    conflicts[p]=str(exc)

REPORT.parent.mkdir(parents=True,exist_ok=True)
REPORT.write_text(json.dumps({"upstream":TARGET,"prepared":sorted(planned),"conflicts":conflicts,"deferred":sorted(deferred)},ensure_ascii=False,indent=2)+"\n")
print(REPORT.read_text())
if conflicts:
    raise SystemExit("iOS candidate blocked by overlapping edits; no product files written")

for p,data in planned.items():
    dest=ROOT/p
    dest.parent.mkdir(parents=True,exist_ok=True)
    dest.write_bytes(data)
    if p.startswith("Tools/test_"):
        dest.chmod(0o755)
for p in manifest:
    digest=hashlib.sha256((ROOT/p).read_bytes()).hexdigest()
    if digest!=manifest[p]:
        require(p in planned,"Unapproved protected change: "+p)
        manifest[p]=digest
for p in ["App/AppDelegate.swift","App/Info.plist","App/ProjectionActivity.swift","ProjectionWidget/Info.plist","ProjectionWidget/ProjectionWidget.swift","ProjectionWidget/Localizable.xcstrings"]:
    manifest[p]=hashlib.sha256((ROOT/p).read_bytes()).hexdigest()
MANIFEST.write_text(json.dumps(manifest,ensure_ascii=False,sort_keys=True,indent=2)+"\n")
subprocess.run(["python3","Tools/verify_axilane.py"],cwd=ROOT,check=True)

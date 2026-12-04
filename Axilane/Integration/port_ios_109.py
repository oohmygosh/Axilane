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


def reviewed_merge(p, base, local, remote):
    """Resolve known overlapping structural edits without choosing a whole side."""
    b,c,u=[x.decode() for x in (base,local,remote)]
    if p == "App/ANTBMSClient.swift":
        # Upstream reuses notification subscriptions; preserve Huangjin's auxiliary sequence.
        old="        item.setNotifyValue(true,for:links[linkIndex].reader)"
        new="""        if next.reader.isNotifying {
            update("等待校验有效的 \\(selectedFamily.shortName) 实时数据…", phase: .waitingForData)
            poll()
        } else {
            item.setNotifyValue(true, for: next.reader)
        }"""
        b=replace(b,old,new)
        c=replace(c,"        } else { item.setNotifyValue(true,for:links[linkIndex].reader) }", """        } else if next.reader.isNotifying {
            update("等待校验有效的 \\(selectedFamily.shortName) 实时数据…", phase: .waitingForData)
            poll()
        } else {
            item.setNotifyValue(true, for: next.reader)
        }""")
        # The upstream change introduces 'next' and the shared subscription identity check.
        old="                nextChannel();return"
        new="""                if selectedFamily == .ant, lastValidAt != nil {
                    failConnection(CWL("蚂蚁 BMS 实时数据中断，正在重连已选设备"))
                } else {
                    nextChannel()
                }
                return"""
        # Scope to the telemetry timeout rather than the subscription callback.
        def timeout(s):
            a=s.index("if now-(lastValidAt ?? channelAt)")
            return s[:a]+replace(s[a:],old,new)
        b,c=timeout(b),timeout(c)
    elif p=="App/NinebotOutput.swift":
        # Insert upstream probe beside the independent queue name, not instead of it.
        a=u.index("    /// Use the same source port")
        z=u.index("    private let queue",a)
        probe=u[a:z]
        b=replace(b,"    private let queue",probe+"    private let queue")
        c=replace(c,"    private let queue",probe+"    private let queue")
        # Local cadence intentionally removes the asynchronous JPEG scheduling path.
        # The upstream change to the removed path is irrelevant; keep recovery on the live path.
        a=u.index("        // A map update can arrive")
        z=u.index("        private func sendJPEGFrame",a)
        u=u[:a]+u[a:z].replace("catch { self.handleTransportError(error) }","catch { self.fail(error) }")+u[z:]
    elif p=="App/NativeReceiver.swift":
        # Add the new independent Kove transport alongside, not by restoring the retired
        # kove24 / lease implementation or losing Axilane's bounded frame queues.
        def native(s, old):
            s=replace(s,"    private let motorcycle = MotorcycleOutput(name: \"motorcycle\")",
                "    private let motorcycle = MotorcycleOutput(name: \"motorcycle\")\n    private let kove800XEY = Kove800XEYOutput()")
            anchor="                if profile.transport == "+(".kove24 {" if old else ".easyConn {")
            s=replace(s,anchor,"""                if profile.transport == .kove800XEY {
                    self.kove800XEY.start(targetAddress: address.isEmpty ? profile.defaultAddress : address,
                                          width: profile.width, height: profile.height, onState: state, onLog: log, requestKeyframe: keyframe)
                } else if profile.transport == """+(".kove24 {" if old else ".easyConn {"))
            s=replace(s,"        motorcycle.stop()","        motorcycle.stop()\n        kove800XEY.stop()")
            s=replace(s,"                media.onVideo =","                var reportedProjectionVideo = false\n                let projectionVideoReady = onProjectionVideoReady\n                media.onVideo =")
            s=replace(s,"                    let keyframe = Self.containsRandomAccess(data, codec: codec)","""                    let keyframe = Self.containsRandomAccess(data, codec: codec)
                    if keyframe, !reportedProjectionVideo, let projectionVideoReady {
                        reportedProjectionVideo = true
                        DispatchQueue.main.async { projectionVideoReady() }
                    }""")
            anchor="                        if profile.transport == "+(".kove24" if old else ".easyConn")
            s=replace(s,anchor,"                        if profile.transport == .kove800XEY { self.kove800XEY.append(data, codec: codec, keyframe: keyframe) }\n                        else if profile.transport == "+(".kove24" if old else ".easyConn"))
            return s
        b,c=native(b,True),native(c,False)
        # Align declaration and stop order in the ancestor with the actual upstream.
        b=replace(b,"    private let kove800XEY = Kove800XEYOutput()\n    private let kove24 = KoveOutput()",
                    "    private let kove24 = KoveOutput()\n    private let kove800XEY = Kove800XEYOutput()")
        b=replace(b,"        kove800XEY.stop()\n", "")
        b=replace(b,"        kove24.stop()\n","        kove24.stop()\n        kove800XEY.stop()\n")
        # Preserve local conditional browser forwarding while importing the first-frame event.
        event="""                    if configuration.videoOutputPort != nil, keyframe, !self.receivedBrowserVideo {
                        self.receivedBrowserVideo = true
                        DispatchQueue.main.async { [weak self] in self?.onFirstBrowserVideo?() }
                    }"""
        require(event in u,"Missing upstream browser callback")
        b=replace(b,"                    self.videoOutput.append(data, codec: codec)\n","                    self.videoOutput.append(data, codec: codec)\n"+event+"\n")
        c=replace(c,"                    if configuration.videoOutputPort != nil { self.videoOutput.append(data, codec: codec) }\n","                    if configuration.videoOutputPort != nil { self.videoOutput.append(data, codec: codec) }\n"+event+"\n")
    elif p=="App/ReceiverViewController.swift":
        # The upstream moved the output switch into a separate method. Perform the
        # same purely structural move on both old versions first, so local rows survive.
        wrapper=u[u.index("    fileprivate func headUnitPage()"):u.index("        switch outputMode {",u.index("    private func headUnitConnectionSections()"))]
        def controller(s):
            a=s.index("    fileprivate func headUnitPage()")
            z=s.index("    private func airPlayOutputSections()",a)
            chunk=s[a:z]
            start=chunk.index("            switch outputMode {")
            end=chunk.rindex("        }\n    }")
            body=chunk[start:end]
            body="\n".join(line[4:] if line.startswith("    ") else line for line in body.split("\n"))
            s=s[:a]+wrapper+body+"    }\n\n"+s[z:]
            # Introduce only the two newly allocated IDs. Keep existing raw IDs, order,
            # the independent koveInstrument entry and disabled unsupported profiles.
            s=replace(s,"        case shouqu5 = 47, shouqu62 = 48",
                      "        case kove800XHard = 46\n        case shouqu5 = 47, shouqu62 = 48\n        case shouqu5JPEG = 49")
            import re
            s=re.sub(r"(static let menuOrder: \[Self\] = \[)([^\n]+)(\])", lambda m:m[1]+m[2].replace(".shouqu5, .shouqu62",".shouqu5, .shouqu5JPEG, .shouqu62")+", .kove800XHard"+m[3],s,count=1)
            s=replace(s,"            case .shouqu5: return .shouqu5","            case .shouqu5: return .shouqu5\n            case .shouqu5JPEG: return .shouqu5JPEG")
            s=replace(s,".kove800XEasyConn, .kove800XTravel24]),",".kove800XEasyConn, .kove800XTravel24, .kove800XHard]),")
            return s
        b,c=controller(b),controller(c)
        # Brand substitutions already made on the local side are normalized on both
        # upstream texts to avoid false conflicts in new/moved UI strings.
        def brand(s):
            return s.replace("https://github.com/xmz28/CarWithin","https://github.com/oooooohmygad/Axilane").replace("CarWithin","Axilane").replace(".systemBlue",".instrumentTeal")
        b,u=brand(b),brand(u)
        # Upstream auto-start excludes a preset that Axilane deliberately never exposed.
        u=u.replace("outputMode.zeehoProfile != nil && outputMode != .qjSaisai450","outputMode.zeehoProfile != nil")
        # The new case is already in both transformed inputs.
    try:
        return merge_content(p,b.encode(),c.encode(),u.encode())
    except Exception:
        # Diagnostic only: exact diff3 blocks for manual review; never commit markers.
        import tempfile
        with tempfile.TemporaryDirectory() as d:
            files=[Path(d)/n for n in ("local","base","upstream")]
            for f,data in zip(files,(c,b,u)):
                f.write_text(data)
            result=subprocess.run(["git","merge-file","-p","--diff3",*map(str,files)],capture_output=True,text=True)
            import re
            for hunk in re.findall(r"(?ms)^<<<<<<< .*?^>>>>>>> [^\n]*",result.stdout):
                print("UNRESOLVED",p,"\n",hunk[:18000])
        raise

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
            candidate=reviewed_merge(p,base,local,remote)
        if p=="App/ReceiverViewController.swift":
            s=candidate.decode()
            s=replace(s,'url.scheme?.lowercased() == "carwithin"','url.scheme?.lowercased() == "axilane"')
            s=s.replace("打开 CarWithin","打开 Axilane")
            candidate=s.encode()
        if p=="Tools/test_first_video.sh":
            # The product's Huangjin decoder lives in its own physical module.
            test=candidate.decode()
            test=replace(test,"Sources/TDSCarKitCore/*.swift Sources/TDSCarKitCore/Vendor/BigInt/*.swift", "Sources/TDSCarKitCore/*.swift Sources/TDSCarKitCore/Axilane/BMS/BMSHuangjin.swift Sources/TDSCarKitCore/Vendor/BigInt/*.swift")
            candidate=test.encode()
        if p=="Tools/MotorcycleProtocolSmoke.swift":
            test=candidate.decode()
            import re
            test,n=re.subn(r'MotorcycleProfile\.allCases\.count == (31|32), "profile list"', 'MotorcycleProfile.allCases.count == 33, "profile list"',test,count=1)
            require(n==1,"Unexpected motorcycle count fixture")
            test=replace(test,'        try expect(MotorcycleProfile.allCases.count == 33, "profile list")', '''        try expect(MotorcycleProfile.allCases.count == 33, "profile list")
        try expect(MotorcycleProfile.kove800XHard.transport == .kove800XEY && MotorcycleProfile.kove800XHard.width == 592 && MotorcycleProfile.kove800XHard.height == 800 && MotorcycleProfile.kove800XHard.fps == 30, "KOVE 800X Hard preset")
        try expect(MotorcycleProfile.shouqu5JPEG.transport == .shouqu && MotorcycleProfile.shouqu5JPEG.width == 800 && MotorcycleProfile.shouqu5JPEG.height == 480 && MotorcycleProfile.shouqu5JPEG.shouquVideoSize == nil, "Shouqu 5 JPEG preset")''')
            candidate=test.encode()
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

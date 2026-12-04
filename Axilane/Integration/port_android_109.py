#!/usr/bin/env python3
"""Explicit, one-time Android 1.0.9 product adaptation from the verified mirror."""
import hashlib
import json
import shutil
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MIRROR = ROOT / "Upstream/CarWithin"
PREFIX = "Upstream/CarWithin/"
BASE = "e7bfd8da0f033ccdcee94e563b6dfc030734f8ed"
TARGET = "65c7096f8605b5b5042aa7e0bbfc79676fad5350"
JAVA = "android/app/src/main/java/com/example/carwithin/"
MANIFEST = ROOT / "Tools/axilane-protected.json"
assert json.loads((ROOT / "Upstream/revision.json").read_text())["commit"] == TARGET
subprocess.run(["python3", "Tools/verify_axilane.py"], cwd=ROOT, check=True)
manifest = json.loads(MANIFEST.read_text())
authorized = set()
def read(p):
    return (ROOT/p).read_text(encoding="utf-8")
def upstream(p):
    return (MIRROR/p).read_text(encoding="utf-8")
def write(p, data):
    dest = ROOT/p
    dest.parent.mkdir(parents=True, exist_ok=True)
    dest.write_text(data, encoding="utf-8")
    authorized.add(p)
def replace(s, old, new):
    if old not in s:
        raise ValueError("Missing adaptation anchor: " + old[:180])
    return s.replace(old, new, 1)

# Preserve all Axilane-owned presentation and version settings. Import the mutually
# dependent upstream Android protocol/service/feature files as a reviewed version.
special = {JAVA+"MainActivity.kt", JAVA+"AndroidUpdates.kt", JAVA+"ui/theme/Theme.kt",
           "android/app/build.gradle.kts", JAVA+"InstrumentOutput.kt"}
paths = subprocess.check_output(["git", "diff", "--no-renames", "--name-only", "-z", BASE, "HEAD", "--", PREFIX+"android"], cwd=ROOT).decode().split("\0")
for source in paths:
    if not source:
        continue
    p = source.removeprefix(PREFIX)
    if p in special or not (p.startswith("android/app/src/") or p == "android/THIRD_PARTY_NOTICES.md"):
        continue
    if p in manifest:
        raise ValueError("Unexpected protected path in upstream import: "+p)
    src = MIRROR/p
    if not src.is_file():
        raise ValueError("Unexpected upstream deletion: "+p)
    dest = ROOT/p
    dest.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(src, dest)
    authorized.add(p)
    if p == "android/app/src/main/AndroidManifest.xml":
        write(p, read(p).replace("Theme.CarWithin", "Theme.Axilane"))

# Keep the independently owned AE4i preset; use upstream session and handshake.
p = JAVA+"InstrumentOutput.kt"
s = upstream(p)
s = replace(s, "import android.content.Context", "import android.content.Context\nimport com.example.carwithin.feature.output.Ae4iProfile")
s = replace(s, "StreamProfile.zeehoAe4i()", "Ae4iProfile.create()")
write(p,s)

# Integrate Bouncy Castle without changing app ID, version allocation or release policy.
p = "android/app/build.gradle.kts"
s = read(p)
s = replace(s, '    testImplementation(libs.junit)', '    implementation("org.bouncycastle:bcprov-jdk18on:1.79")\n    testImplementation(libs.junit)')
s = replace(s, "    compileOptions {", '    packaging {\n        resources.excludes += "org/bouncycastle/pqc/crypto/picnic/*.bin.properties"\n    }\n    compileOptions {')
write(p,s)

# The full download flow is reused, but never discovers or accepts CarWithin releases.
p = JAVA+"AndroidUpdates.kt"
s = upstream(p).replace("xmz28/CarWithin", "oooooohmygad/Axilane").replace("CarWithin-Android", "Axilane-Android")
s = replace(s, 'private const val MANIFEST = "update.json"', 'private const val MANIFEST = "android-update.json"')
s = replace(s, 'Regex("(?:android-)?v[0-9]+(?:\\\\.[0-9]+){1,2}")', 'Regex("android-v[0-9]+(?:\\\\.[0-9]+){3}")')
s = replace(s, 'Regex("[0-9]+(?:\\\\.[0-9]+){1,2}")', 'Regex("[0-9]+(?:\\\\.[0-9]+){3}")')
s = replace(s, 'if (manifest == null && !(includeLegacy && tag.startsWith("android-") && apk != null)) return null', 'if (manifest == null) return null')
s = replace(s, 'val matchesTag = if (tag.startsWith("android-")) tag == "android-v$version"\n            else tag == "v$version" || declaredTag == tag', 'val matchesTag = tag == "android-v$version"')
s = replace(s, 'build > 0 && minSdk', 'build > 0 && build == version.substringAfterLast(\'.\').toIntOrNull() && minSdk')
write(p,s)
for name in ["AndroidReleaseDetails.kt","UpdateFileProvider.kt","UpdateInstallDialog.kt","ProjectionService.kt"]:
    p=JAVA+name
    # Keep upstream copyright / notices; product-facing labels only.
    write(p,read(p).replace('"CarWithin ', '"Axilane ').replace('"CarWithin"', '"Axilane"').replace("安装的 CarWithin", "安装的 Axilane"))

# Expand the existing brand-owned picker, including the browser as a direct entry.
p = JAVA+"ui/brand/OutputPicker.kt"
s = read(p)
s = replace(s, 'import androidx.compose.foundation.layout.Column', 'import androidx.compose.foundation.rememberScrollState\nimport androidx.compose.foundation.verticalScroll\nimport androidx.compose.foundation.layout.Column')
s = replace(s, '"极核" to listOf(InstrumentModel.ZEEHO, InstrumentModel.ZEEHO_AE4I)', '"极核" to listOf(InstrumentModel.ZEEHO, InstrumentModel.ZEEHO_AE5I, InstrumentModel.ZEEHO_SEPLUS, InstrumentModel.ZEEHO_AE2, InstrumentModel.ZEEHO_AE4I),\n        "首驱" to listOf(InstrumentModel.SHOUQU_43, InstrumentModel.SHOUQU_FIVE, InstrumentModel.SHOUQU_62),\n        "凯越" to listOf(InstrumentModel.KOVE_625X, InstrumentModel.KOVE_450RR_MAN_ISLAND_2),\n        "摩托莫里尼" to listOf(InstrumentModel.MORINI_XCAPE_1200)')
s = replace(s, 'Column {\n                    if (brand == null) {', 'Column(Modifier.verticalScroll(rememberScrollState())) {\n                    if (brand == null) {\n                        TextButton(onClick = { if (enabled) onSelect(InstrumentModel.BROWSER); open = false }, enabled = enabled, modifier = Modifier.fillMaxWidth()) { Text(InstrumentModel.BROWSER.title + if (current == InstrumentModel.BROWSER) "  ✓" else "") }')
s = replace(s, 'it.profile.isAvailable()', 'it.profile?.isAvailable() == true')
write(p,s)

p = JAVA+"ui/brand/PhoneDashboard.kt"
s = read(p)
s = replace(s, '        Column(Modifier.padding(16.dp)) {','        if (state.model.isInstrument) Column(Modifier.padding(16.dp)) {')
write(p,s)
p = JAVA+"ui/brand/PhoneSettings.kt"
s = read(p).replace("listOf(20, 25, 30)", "listOf(20, 30, 60)")
s = s.replace("帧率适用于本机 CarLife 与九号 5 寸；其他仪表使用各自的预设。", "本机 CarLife 请求帧率；九号 5 寸输出最高 30 FPS，其他仪表使用各自预设。")
write(p,s)

# Adopt upstream feature/navigation wiring, but retain the exact existing home
# hierarchy and startup. Browser panel and BMS/PiP use the newly imported services.
p = JAVA+"MainActivity.kt"
local = read(p)
s = upstream(p)
s = replace(s, "import com.example.carwithin.ui.theme.CarWithinTheme", "import com.example.carwithin.ui.theme.AxilaneTheme\nimport com.example.carwithin.ui.theme.PulseGraphite\nimport com.example.carwithin.ui.brand.PulseStartup\nimport com.example.carwithin.ui.brand.PhoneDashboard\nimport com.example.carwithin.ui.brand.OutputPicker")
s = replace(s, "setContent { CarWithinTheme { Interface() } }", "setContent { AxilaneTheme { PulseStartup { Interface() } } }")
s = s.replace('Page.HOME -> "CarWithin"', 'Page.HOME -> "Axilane"').replace('Page.OUTPUT -> "输出设置"', 'Page.OUTPUT -> "连接设置"')
s = s.replace('Text("CarWithin",', 'Text("Axilane",').replace('R.drawable.carwithin_ios_icon','R.drawable.axilane_mark').replace('"CarWithin Android 1.0.8"', '"Axilane Android 更新预览"').replace('"android-v1.0.8"', '"android-v1.0.0.2"').replace('Update(release, "1.0.8"', 'Update(release, "1.0.0.2"')
s = s.replace('autoOpenAlipay = page == Page.COFFEE && visiblePage == page && coffeeFromSettings', 'autoOpenAlipay = false')
s = s.replace('listOf("CarNine-NOTICE.txt", "KCP-LICENSE.txt")','listOf("CarNine-NOTICE.txt", "KCP-LICENSE.txt", "BouncyCastle-LICENSE.txt", "DL-BMS-LICENSE.txt")')
a=s.index("    private fun Home(")
z=s.index("    @Composable\n    private fun ModelSelector",a)
la=local.index("    private fun Home(")
lz=local.index("    @Composable\n    private fun Output(",la)
home=local[la:lz]
home=replace(home, "        PhoneDashboard(state, showOutput, {", "        val colors = MaterialTheme.colorScheme\n        PhoneDashboard(state, showOutput, {")
home=replace(home, 'AndroidView(modifier = Modifier.fillMaxSize(), factory = { PreviewView(it, service) })', 'AndroidView(modifier = Modifier.fillMaxSize(), factory = { PreviewView(it, service) })\n                        val card by service.batteryCard.frame.collectAsState()\n                        BatteryOverlay(card, Modifier.fillMaxSize())')
home=replace(home, 'if (state.carLifeRunning) TextButton(onClick = fullScreen) { Text("全屏") }', 'if (state.carLifeRunning) TextButton(onClick = fullScreen) { Text("全屏") }')
home=replace(home, '                Text(state.source,', '                if (state.carLifeRunning && packageManager.hasSystemFeature(PackageManager.FEATURE_PICTURE_IN_PICTURE)) {\n                    TextButton(onClick = { openFloatingWindow(state) }) { Text("悬浮窗") }\n                }\n                Text(state.source,')
browser=s[s.index("        if (state.model == InstrumentModel.BROWSER) {",a):s.index("        if (state.carLifeRunning && showLiveSurface)",a)]
home=home[:home.rfind("    }")] + browser + "    }\n\n"
s=s[:a]+home+s[z:]
a=s.index("    private fun ModelSelector(")
z=s.index("    @Composable\n    private fun Output(",a)
s=s[:a]+'''    private fun ModelSelector(service: ProjectionService, state: ProjectionState) {
        OutputPicker(state.model, !state.carLifeRunning && !state.outputRunning && !state.connected && !state.connecting, service::selectModel)
    }

    @Composable
    private fun OutputSelectionMark(selected: Boolean) {
        if (selected) Icon(Icons.Outlined.Check, "当前选中")
        else Spacer(Modifier.size(24.dp))
    }

'''+s[z:]
# Reuse brand group surfaces throughout feature pages, including support content.
a=s.index("    Column(verticalArrangement = Arrangement.spacedBy(7.dp)) {",s.index("internal fun Group("))
z=s.index("\n}\n",a)
s=s[:a]+'    com.example.carwithin.ui.brand.Group(title, content = content)'+s[z:]
s=s.replace('UiColor(0xFF080F24)', 'PulseGraphite').replace('UiColor(0xFF030819)', 'PulseGraphite')
write(p,s)

# Every changed protected file is authorized explicitly above; never bless drift.
for p in manifest:
    actual = hashlib.sha256((ROOT/p).read_bytes()).hexdigest()
    if actual != manifest[p]:
        if p not in authorized:
            raise ValueError("Unexpected protected change: "+p)
        manifest[p] = actual
# Guard the new integration points; retain all earlier protected paths.
for p in [JAVA+"MainActivity.kt", JAVA+"InstrumentOutput.kt", JAVA+"ProjectionService.kt", "android/app/src/main/AndroidManifest.xml"]:
    manifest[p] = hashlib.sha256((ROOT/p).read_bytes()).hexdigest()
MANIFEST.write_text(json.dumps(manifest, ensure_ascii=False, indent=2, sort_keys=True)+"\n", encoding="utf-8")
subprocess.run(["python3", "Tools/verify_axilane.py"], cwd=ROOT, check=True)
print("Android integration prepared:", len(authorized), "files; protected:", len(manifest))

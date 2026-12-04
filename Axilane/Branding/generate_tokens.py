#!/usr/bin/env python3
"""Generate native brand bindings from the single cross-platform source."""
import json
from pathlib import Path
import sys

root = Path(__file__).resolve().parents[2]
spec = json.loads((root / "Axilane/Branding/design-tokens.json").read_text())
colors = spec["colors"]
numbers = {**spec["layout"], **spec["startup"]}
contours = spec["mark"]["contours"]
k = "// Generated from Axilane/Branding/design-tokens.json. Do not edit directly.\npackage com.hanlinlin.axilane.ui.theme\n\nimport androidx.compose.ui.graphics.Color\n\n"
k += "\n".join(f"val Pulse{n.capitalize()} = Color(0xFF{v})" for n,v in colors.items())
k += "\n\ninternal object PulseDesign {\n"
k += "\n".join(f"    const val {n} = {v}" for n,v in numbers.items())
k += "\n    val contours = listOf(\n"
k += ",\n".join("        listOf(" + ", ".join(f"{x}f to {y}f" for x,y in c["points"]) + ")" for c in contours)
k += "\n    )\n}\n"
s = '// Generated from Axilane/Branding/design-tokens.json. Do not edit directly.\nimport UIKit\n\n/// Independent product identity, shared by upstream integration adapters.\nenum AxilaneBrand {\n    static let name = "Axilane"\n    static let repository = "oooooohmygad/Axilane"\n'
s += "\n".join(f"    static let {n} = UIColor(red: {int(v[:2],16)}/255, green: {int(v[2:4],16)}/255, blue: {int(v[4:],16)}/255, alpha: 1)" for n,v in colors.items())
s += "\n" + "\n".join(f"    static let {n}: CGFloat = {v}" for n,v in numbers.items())
s += "\n    static let contours: [[CGPoint]] = [\n"
s += ",\n".join("        [" + ", ".join(f".init(x: {x}, y: {y})" for x,y in c["points"]) + "]" for c in contours)
s += "\n    ]\n}\n"
outputs = {"Axilane/Branding/AxilaneBrand.swift":s,"android/app/src/main/java/com/hanlinlin/axilane/ui/theme/Color.kt":k}
def vector_paths(indent):
    return "\n".join(
        indent + '<path android:fillColor="#' + colors[c["color"]] + '" android:pathData="M' +
        " L".join(f"{x},{y}" for x,y in c["points"]) + ' Z"/>'
        for c in contours
    )
mark = '<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="100dp" android:height="100dp" android:viewportWidth="100" android:viewportHeight="100">\n'
mark += '    <path android:fillColor="#' + colors["graphite"] + '" android:pathData="M20,0 H80 Q100,0 100,20 V80 Q100,100 80,100 H20 Q0,100 0,80 V20 Q0,0 20,0 Z"/>\n'
mark += vector_paths("    ") + "\n</vector>\n"
launcher = '<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="108dp" android:height="108dp" android:viewportWidth="100" android:viewportHeight="100">\n'
launcher += '    <group android:pivotX="50" android:pivotY="50" android:scaleX="0.75" android:scaleY="0.75">\n'
launcher += vector_paths("        ") + "\n    </group>\n</vector>\n"
outputs["android/app/src/main/res/drawable/axilane_mark.xml"] = mark
outputs["android/app/src/main/res/drawable/ic_launcher_foreground.xml"] = launcher
for path, content in outputs.items():
    target = root / path
    if "--check" in sys.argv:
        if target.read_text() != content:
            sys.exit("Brand binding drift: " + path)
    else:
        target.write_text(content)
print("Axilane shared native brand bindings verified" if "--check" in sys.argv else "Axilane native brand bindings generated")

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
k = "// Generated from Axilane/Branding/design-tokens.json. Do not edit directly.\npackage com.example.carwithin.ui.theme\n\nimport androidx.compose.ui.graphics.Color\n\n"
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
outputs = {"Axilane/Branding/AxilaneBrand.swift":s,"android/app/src/main/java/com/example/carwithin/ui/theme/Color.kt":k}
for path, content in outputs.items():
    target = root / path
    if "--check" in sys.argv:
        if target.read_text() != content:
            sys.exit("Brand binding drift: " + path)
    else:
        target.write_text(content)
print("Axilane shared native brand bindings verified" if "--check" in sys.argv else "Axilane native brand bindings generated")

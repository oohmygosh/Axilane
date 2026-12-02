# MotoLink Design — brand foundation

Scope: iOS icon and startup only. Existing controls, protocol implementation and update behavior remain unchanged.

- Direction: original ML monogram, angular and compact, one continuous silhouette; inspired by the reference ZEEHO startup's pacing, not its trademark.
- Canvas: #080E14; mark: #F5F5F7. Keep the icon opaque, square and free of baked-in corner masks; iOS supplies its own mask.
- Typography: native system SF Pro via UIFont.systemFont, 21 pt semibold for the startup wordmark. No external font assets.
- Motion: contour 0–0.30 s; fill reveal 0.22–0.46 s; wordmark 0.38–0.62 s; fade out 0.88–1.10 s. Reduce Motion: static mark and short fade. No network or fake loading.
- Layout: centered 108 × 52 pt symbol, 15 pt separation to label. Dark launch background matches overlay.
- References: https://github.com/pbakaus/impeccable ; https://github.com/VoltAgent/awesome-design-md/blob/main/design-md/apple/DESIGN.md ; https://developer.apple.com/design/human-interface-guidelines/app-icons ; https://developer.apple.com/design/human-interface-guidelines/motion
- Future UI: adopt semantic system colors and dynamic type; do not reskin existing UI in this change.

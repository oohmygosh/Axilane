#!/bin/bash
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
# Compile the actual latest-only mailbox without importing Apple-only CoreVideo on Linux.
{ echo 'import Foundation'; if [[ "$(uname -s)" != Darwin ]]; then echo 'func autoreleasepool<T>(invoking body: () throws -> T) rethrows -> T { try body() }'; fi; sed -n '/^final class LatestWork<Value>/,$p' "$root/Axilane/Features/Video/InstrumentPixelBufferPool.swift"; } > "$work/LatestWork.swift"
swiftc -swift-version 5 -parse-as-library "$work/LatestWork.swift" "$root/Sources/TDSCarKitCore/Localization.swift" "$root/App/CarPlayControls.swift" "$root/Axilane/Features/Handlebar/HandlebarControl.swift" "$root/Tools/ConcurrencyAndHandlebarSmoke.swift" -o "$work/smoke"
"$work/smoke"

# Axilane independent product integration

## Active architecture

- Upstream/CarWithin is an exact read-only snapshot of the upstream Git tree; Upstream/revision.json records its commit and tree.
- App, Sources, android and Axilane are independently maintained product trees. Scheduled synchronization only updates the upstream mirror, never product code.
- Axilane/Branding owns shared tokens and startup presentation. Axilane/Features and independent native adapters retain custom behavior. Tools/axilane-protected.json protects reviewed files with SHA-256.
- The historical overlay engine, manifests and objects are migration records, not the current automatic product integration mechanism. The port_android_109.py and port_ios_109.py scripts record the one-time reviewed migration; do not rerun them on the integrated tree.

## CarWithin 1.0.9 integration

The pinned upstream commit is 65c7096f8605b5b5042aa7e0bbfc79676fad5350. Android candidate 0b4fdfe29b679d4ff319e585065870df0ff18f68 passed build, tests and APK signature validation. iOS candidate 519ede8bd1b53d70f9705ee5caac3c4b2a964473 passed BMS, handlebar, instrument, first-video and update regression checks, and unsigned IPA with embedded Widget build. The final branch combines their product trees and protection manifests without replacing the upstream mirror. iOS supporter-directory changes were deferred; hardware interoperability and signed Live Activity installation still require device validation.

## Release and verification

CI checks protected files, shared branding, mirror isolation, independent version allocation, platform tests and builds, including first-video and embedded widget metadata checks. CI does not allocate release tags. The independent manual platform release workflow remains separate; public IPA is identity-free, and Android publication requires the existing stable signing keystore. Never commit private credentials. Retain original AGPL and third-party notices.

For future integration, review upstream changes against the active product, resolve real semantic overlaps explicitly, update only authorized protected hashes, validate both platforms, and merge through a reviewed pull request. Do not automatically overwrite the product from the mirror.

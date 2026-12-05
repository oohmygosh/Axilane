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

## Hanlinlin application identity migration

The official application identifier is now `com.hanlinlin.axilane` on both platforms. Android sources and tests use the same namespace; the iOS extension uses `com.hanlinlin.axilane.ProjectionWidget`. This is an installation identity change, not a compatible in-place upgrade from the former identifier. Users must retain the old app until they have recovered their settings, and sign the new iOS app and extension for their device. No old app data is automatically copied. Original upstream source and historical migration records remain unchanged. `migrate_hanlinlin_identity.py` is a one-time migration record, not a recurring sync script.

Platform release tags allocate three-part versions independently, with separate monotonically increasing build numbers. The version baseline records the last allocated version at migration; CI computes a candidate without creating tags. The build and publication checks require package identity, version, filename, update metadata, size and hash to agree. Existing legacy releases are retained; the new update clients reject manifests without the new identity.

## CarWithin 1.0.10 integration candidate

PR #10 (`integration/carwithin-1.0.10`) adds reviewed upstream changes without replacing the independent product trees. Kove 450RR authenticated source lifecycle, source isolation and recovery are included; CI requires the Kove protocol, media and source regression suites. GitHub Actions uses official Android dependency repositories, while local builds retain mirror support. The candidate must pass both platform builds and protection checks before merging. Hardware behavior and production signing are separate acceptance steps. Historical overlay records remain unchanged; mirror revision does not establish the accepted product baseline.

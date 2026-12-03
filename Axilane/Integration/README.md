# Axilane overlay integration

## Source of truth

- `Upstream/CarWithin/`: complete, unmodified upstream tree. Never edit it for product changes.
- `Axilane/Branding/`, `Axilane/Features/`, `Axilane/Release/`, and other Axilane-specific directories: independent product modules.
- `Axilane/Integration/overlay.json` and `Objects/`: content-addressed before/after blobs of **every** tracked product delta relative to the last active upstream commit; includes additions, edits, deletions and executable modes.
- `Axilane/Integration/Changes.patch`: generated review/export diff, not the authoritative replay source.
- `customization-inventory.json`: original migration inventory; `backup/axilane-custom-20261203` preserves the original complete product.
- Root App, Sources, Android and project files are the materialized compatibility build tree. Existing local workflows remain usable. Edit Axilane-specific modules directly; existing root customizations are captured on each sync. Shared implementation still needs further method-level extraction; the overlay preserves the complete changes in the meantime.

## Automated integration

The sync workflow mirrors upstream and captures every current custom delta on main before attempting a candidate. The mirror is always separate from the active product baseline. The candidate starts from the exact new upstream root and reapplies custom differences, with explicit ownership of brand resources, product documents, legacy project removal and independent product configuration. Disjoint line edits, disjoint token edits and disjoint structured values are combined automatically. A genuine overlapping edit, binary conflict or incompatible add/delete is reported instead of silently discarding a side. No normal Git merge or manual merge PR is required.

The iOS candidate job runs with read-only repository permissions and no release credentials, regenerates Xcode references, checks protected sources, runs regression tests and builds an identity-free IPA. The Android job builds and tests the identical commit. A separate write-only promotion step checks ancestry, mirror identity, trusted workflow files, private-path guards and the current main head before a normal fast-forward push. No IPA is published by the sync workflow.

## Safety and maintenance

A new upstream API can still break a custom caller. No automatic system can promise both arbitrary future API compatibility and preservation of all behavior. The workflow leaves the active root unchanged if integration or tests fail; the complete updated upstream snapshot and custom overlay remain available. Check the integration report artifact. Resolve actual semantic overlaps by extracting an adapter or revising the independent customization, not by discarding upstream or Axilane logic.

The original AGPL and third-party licenses are retained; new upstream notices are also retained in the full mirror. The original protected hashes are verified before capture; only successfully integrated shared files may receive updated hashes, followed by regression/build validation. No credentials are stored in the overlay or release artifacts. Local private identity directories must remain untracked.

The Axilane independent release version and update URL stay unchanged on synchronization; the recorded upstream version advances only after a successful materialization. Publishing remains separate and requires the existing release flow.

## Android presentation boundary

Axilane owns the exact Android presentation paths in `Tools/axilane-brand-paths.txt`, including Compose theme tokens, typography, `ui/brand/AxilaneComponents.kt`, native window themes and launcher resources. These files are retained on upstream integration and checked against the reviewed SHA-256 manifest. Do not mark the entire Android tree or MainActivity as product-owned: the activity remains a shared integration adapter and its state, permissions, navigation and service callbacks continue through three-way merge. A conflicting upstream API or UI adapter change must block integration rather than overwrite either side. The upstream mirror preserves all upstream presentation changes for review.

For changes to a brand-owned file, review its diff and update only the corresponding protected hash; the brand path list itself is protected. Build and unit-test Android before promotion. The root Android tree is the materialized build tree, not the upstream mirror.

## Cross-platform presentation

The canonical shared brand data is `Axilane/Branding/design-tokens.json`. Run `python3 Axilane/Branding/generate_tokens.py` to regenerate native Swift/Kotlin bindings and Android vector artwork; use `--check` to detect drift. Review affected protection hashes explicitly before committing. Existing iOS image assets remain separate and must be regenerated/reviewed if the master mark changes.

Android `ui/brand/PulseStartup.kt`, `PhoneDashboard.kt` and `PhoneSettings.kt` are product-owned. The Activity connects their callbacks to actual platform services. CarLife remains the Android source; iOS CarPlay receiver, BMS, browser streaming, expanded instrument protocols, media keys and PiP are not claimed to be implemented by this presentation change. Port those separately through tested native adapters; never expose a working-looking control without a working backend.

## Architecture 2.0: mirror-only synchronization

The active scheduled sync writes only Upstream/CarWithin and Upstream/revision.json. App, Sources, android and Axilane are product-owned trees. The old overlay engine is retained for historical/manual migration only and is not invoked by the scheduled workflow. Upstream feature adoption requires a reviewed product adaptation.

CI verifies iOS and Android independently without allocating release versions. The manual platform release workflow allocates a version from platform tags, records a tag after a successful build even if publication is disabled, and optionally publishes a platform-specific release. The legacy iOS workflow delegates to it. Public iOS packages are identity-free. The previous personal encrypted and bundled publication modes are no longer available through this workflow; local private builds remain available. Android publication requires a stable signing keystore secret to avoid randomly changing signing identity between builds.

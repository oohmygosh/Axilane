#!/usr/bin/env bash
set -euo pipefail
echo 'Legacy local publisher retired: use GitHub Actions / Build and release Axilane platforms / ios.' >&2
echo 'For a local unsigned IPA only, run bash build_ipa.sh --public.' >&2
exit 1

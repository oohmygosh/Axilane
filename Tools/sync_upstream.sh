#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
exec bash Axilane/Sync/sync.sh "$@"

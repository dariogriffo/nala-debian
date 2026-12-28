#!/bin/bash
# Builds every suite's source package, then the .deb of each suite for this
# host's architecture.
#
# Usage: ./build.sh <nala_version> <build_version> [suite...]
set -euo pipefail

nala_VERSION=${1:-}
BUILD_VERSION=${2:-}
if [ -z "$nala_VERSION" ] || [ -z "$BUILD_VERSION" ]; then
    echo "Usage: $0 <nala_version> <build_version> [suite...]"
    echo "Example: $0 0.18.6 1"
    exit 1
fi
shift 2
SUITES=("$@")
[ ${#SUITES[@]} -gt 0 ] || SUITES=(bookworm trixie forky sid jammy noble questing resolute stonking)

case "$(uname -m)" in
    x86_64) ARCH=amd64 ;;
    aarch64) ARCH=arm64 ;;
    *) echo "❌ Unsupported host: $(uname -m)"; exit 1 ;;
esac

./build_src.sh "$nala_VERSION" "$BUILD_VERSION" "${SUITES[@]}"
for suite in "${SUITES[@]}"; do
    ./build_debian.sh "$nala_VERSION" "$BUILD_VERSION" "$suite" "$ARCH"
done

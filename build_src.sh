#!/bin/bash
# Creates one source package per suite (nala_<ver>-<build>~<suite>.dsc and
# .debian.tar.xz), all sharing one nala_<ver>.orig.tar.gz. build_debian.sh
# compiles each suite's .deb from its own .dsc.
#
# nala links libapt-pkg through the rust-apt crate, so the binary is tied to
# the suite's libapt-pkg ABI (libapt-pkg6.0 or libapt-pkg7.0): one build per
# suite. The source packages only differ in debian/changelog.
#
# Usage: ./build_src.sh <nala_version> <build_version> [suite...]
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

PACKAGE_NAME="nala"
UPSTREAM_REPO="volitank/nala"
ORIG_TARBALL="${PACKAGE_NAME}_${nala_VERSION}.orig.tar.gz"
BUILD_DIR="${PACKAGE_NAME}-${nala_VERSION}"

# A rebuild of an upstream version already released here (a +N build bump)
# must ship the very same orig tarball: the pool holds one per upstream
# version and reprepro refuses a different one, and nothing guarantees the
# archive download is byte-identical next time. Reuse the earlier release's copy.
if [ ! -f "$ORIG_TARBALL" ]; then
    for ((b = BUILD_VERSION - 1; b >= 1; b--)); do
        if wget -q "https://github.com/dariogriffo/nala-debian/releases/download/${nala_VERSION}%2B${b}/${ORIG_TARBALL}" -O "$ORIG_TARBALL"; then
            echo "  Reusing $ORIG_TARBALL from release ${nala_VERSION}+${b}"
            break
        fi
        rm -f "$ORIG_TARBALL"
    done
fi

# Upstream only tags releases (v0.18.6), with no release assets: build from
# the tagged source.
if [ ! -f "$ORIG_TARBALL" ]; then
    echo "Downloading upstream source from GitHub..."
    wget -q "https://github.com/${UPSTREAM_REPO}/archive/refs/tags/v${nala_VERSION}.tar.gz" -O "$ORIG_TARBALL"
    echo "  Downloaded $ORIG_TARBALL"
else
    echo "  Using existing $ORIG_TARBALL"
fi

build_source_package() {
    local suite=$1
    local FULL_VERSION="${nala_VERSION}-${BUILD_VERSION}~${suite}"

    echo "  Building source package ${FULL_VERSION}..."

    rm -rf "$BUILD_DIR"
    tar -xf "$ORIG_TARBALL"
    if [ ! -f "$BUILD_DIR/Cargo.lock" ] || ! grep -q "^version = \"${nala_VERSION}\"" "$BUILD_DIR/Cargo.toml"; then
        echo "❌ Unexpected upstream source: no Cargo.lock, or Cargo.toml is not version ${nala_VERSION}"
        exit 1
    fi

    # Upstream's tarball carries its own debian/ (Debian's packaging, native
    # format); ours replaces it.
    rm -rf "$BUILD_DIR/debian"
    cp -r debian "$BUILD_DIR/"

    cat > "$BUILD_DIR/debian/changelog" << EOF2
nala (${FULL_VERSION}) ${suite}; urgency=medium

  * New upstream release ${nala_VERSION}, built against ${suite}'s libapt-pkg.

 -- Dario Griffo <dariogriffo@gmail.com>  $(date -R)
EOF2

    dpkg-source -b "$BUILD_DIR"
    rm -rf "$BUILD_DIR"
}

for suite in "${SUITES[@]}"; do
    build_source_package "$suite"
done

echo ""
ls -la "${PACKAGE_NAME}_"*.dsc "${PACKAGE_NAME}_"*.orig.tar.gz "${PACKAGE_NAME}_"*.debian.tar.xz

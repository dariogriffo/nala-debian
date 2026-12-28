#!/bin/bash
# Compiles the nala .deb for one suite and architecture from that suite's
# source package (see build_src.sh), in a container of that suite, so it
# links against (and depends on) the suite's own libapt-pkg.
#
# The build is native: amd64 on an amd64 host, arm64 on an arm64 host
# (GitHub's ubuntu-24.04-arm runner). Ubuntu packages get the _ubu suffix
# the mirror's download script expects.
#
# Usage: ./build_debian.sh <nala_version> <build_version> <suite> [architecture]
set -euo pipefail

nala_VERSION=${1:-}
BUILD_VERSION=${2:-}
SUITE=${3:-}
ARCH=${4:-amd64}
if [ -z "$nala_VERSION" ] || [ -z "$BUILD_VERSION" ] || [ -z "$SUITE" ]; then
    echo "Usage: $0 <nala_version> <build_version> <suite> [architecture]"
    echo "Example: $0 0.18.6 1 trixie amd64"
    exit 1
fi

case "$SUITE" in
    bookworm|trixie|forky|sid)               BASE_IMAGE="debian:${SUITE}"; SUFFIX="" ;;
    jammy|noble|questing|resolute|stonking)  BASE_IMAGE="ubuntu:${SUITE}"; SUFFIX="_ubu" ;;
    *) echo "❌ Unsupported suite: ${SUITE}"; exit 1 ;;
esac

case "$ARCH" in
    amd64|arm64) ;;
    *) echo "❌ Unsupported architecture: $ARCH (amd64, arm64)"; exit 1 ;;
esac
case "$(uname -m)" in
    x86_64) HOST_ARCH=amd64 ;;
    aarch64) HOST_ARCH=arm64 ;;
    *) HOST_ARCH=$(uname -m) ;;
esac
if [ "$ARCH" != "$HOST_ARCH" ]; then
    echo "❌ $ARCH is compiled natively and this host is $HOST_ARCH"
    exit 1
fi

FULL_VERSION="${nala_VERSION}-${BUILD_VERSION}~${SUITE}"
DSC="nala_${FULL_VERSION}.dsc"
for f in "$DSC" "nala_${FULL_VERSION}.debian.tar.xz" "nala_${nala_VERSION}.orig.tar.gz"; do
    if [ ! -f "$f" ]; then
        echo "❌ $f not found; run ./build_src.sh ${nala_VERSION} ${BUILD_VERSION} first"
        exit 1
    fi
done

echo "==> Building nala ${FULL_VERSION} (${ARCH}) on ${BASE_IMAGE}"

CTX=$(mktemp -d)
trap 'rm -rf "$CTX"' EXIT
cp Dockerfile "$DSC" "nala_${FULL_VERSION}.debian.tar.xz" "nala_${nala_VERSION}.orig.tar.gz" "$CTX/"

IMAGE="nala-build-${SUITE}"
docker build -t "$IMAGE" --build-arg "BASE_IMAGE=${BASE_IMAGE}" --build-arg "DSC=${DSC}" "$CTX"

mkdir -p "$CTX/out"
cid=$(docker create "$IMAGE")
docker cp "${cid}:/out/." "$CTX/out/"
docker rm "$cid" > /dev/null

DEB="$CTX/out/nala_${FULL_VERSION}_${ARCH}.deb"
if [ ! -f "$DEB" ]; then
    echo "❌ Expected $(basename "$DEB"), got:"; ls "$CTX/out"
    exit 1
fi
# nala must not export the compression libraries it carries statically:
# libapt-pkg would bind to them instead of the suite's own.
mkdir "$CTX/x"
dpkg-deb -x "$DEB" "$CTX/x"
exported=$(nm -D --defined-only "$CTX/x/usr/bin/nala" | grep -cE ' (lzma_|ZSTD_|ZDICT_)' || true)
if [ "$exported" -ne 0 ]; then
    echo "❌ usr/bin/nala exports ${exported} lzma/zstd symbols"
    exit 1
fi
cp "$DEB" "nala_${FULL_VERSION}_${ARCH}${SUFFIX}.deb"
echo "  ✅ nala_${FULL_VERSION}_${ARCH}${SUFFIX}.deb"

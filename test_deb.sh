#!/bin/bash
# Installs a built nala .deb in a clean container of its suite (native
# architecture), over the suite's own nala where the archive has one, then
# runs it: nala --version and a real transaction (nala install hello).
#
# Usage: ./test_deb.sh <deb> <suite>
set -euo pipefail

DEB=${1:-}
SUITE=${2:-}
if [ -z "$DEB" ] || [ -z "$SUITE" ] || [ ! -f "$DEB" ]; then
    echo "Usage: $0 <deb> <suite>"
    exit 1
fi
case "$SUITE" in
    bookworm|trixie|forky|sid)               IMAGE="debian:${SUITE}" ;;
    jammy|noble|questing|resolute|stonking)  IMAGE="ubuntu:${SUITE}" ;;
    *) echo "❌ Unsupported suite: ${SUITE}"; exit 1 ;;
esac

docker run --rm -i -v "$(realpath "$DEB"):/tmp/$(basename "$DEB"):ro" "$IMAGE" \
    bash -s "/tmp/$(basename "$DEB")" << 'EOS'
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
DEB=$1
# Ubuntu ships nala in universe, which the minimal images may leave out.
if [ -f /etc/apt/sources.list.d/ubuntu.sources ]; then
    sed -i 's/^Components: main.*/Components: main universe/' /etc/apt/sources.list.d/ubuntu.sources
elif [ -f /etc/apt/sources.list ] && grep -q ubuntu /etc/apt/sources.list \
        && ! grep -qE '^deb .* universe' /etc/apt/sources.list; then
    sed -i 's/ main restricted$/ main restricted universe/' /etc/apt/sources.list
fi
apt-get update -qq
cand=$(apt-cache policy nala | awk '/Candidate/{print $2}')
if [ -n "$cand" ] && [ "$cand" != "(none)" ]; then
    apt-get install -y -qq nala > /dev/null
    echo "  distro nala: $(dpkg-query -W -f='${Version}' nala)"
fi
apt-get install -y -qq "$DEB" > /dev/null
ours=$(dpkg-query -W -f='${Version}' nala)
echo "  installed: $ours"
case "$(basename "$DEB")" in nala_${ours}_*) ;; *) echo "❌ $ours is not $(basename "$DEB")"; exit 1 ;; esac
nala --version
nala install -y hello > /dev/null
hello
EOS
echo "  ✅ $(basename "$DEB") installs and runs on ${SUITE}"

#!/bin/sh
# Runs INSIDE a debian:trixie arm64 container (GitHub's arm runner).
# Debian's Kodi (pinned version), rebuilt with kodi/patches/ only.
set -eux
VER=2:21.2+dfsg-4
R=/w
export DEBIAN_FRONTEND=noninteractive
sed -i 's/^Types: deb$/Types: deb deb-src/' /etc/apt/sources.list.d/debian.sources
apt-get update -q
apt-get install -y -q --no-install-recommends ccache dpkg-dev devscripts quilt fakeroot ca-certificates
apt-get build-dep -y -q "kodi=$VER"

mkdir -p /b && cd /b
apt-get source -q "kodi=$VER"
cd kodi-*/

for p in $R/kodi/patches/*.patch; do
  echo "== $p"; patch -p1 --no-backup-if-mismatch < "$p"
done

export PATH=/usr/lib/ccache:$PATH CCACHE_DIR=$R/.ccache CCACHE_MAXSIZE=3G

if [ "${MODO:-deb}" = check ]; then
  # configure, then compile only the patched objects (quick iteration)
  export DEB_BUILD_OPTIONS="nocheck"
  debian/rules override_dh_auto_configure > /tmp/conf.log 2>&1 || { grep -n -A12 "CMake Error" /tmp/conf.log | head -n 80; exit 1; }
  B=$(ls -d obj-*)
  rc=0
  for o in VideoLayerBridgeDRMPRIME DRMUtils DVDSubtitlesLibass OverlayRenderer RenderManager DRMAtomic DVDVideoCodecDRMPRIME; do
    mk=$(cd $B && grep -rl --include=build.make "/$o.cpp.o:" . | head -1)
    t=$(cd $B && grep -o "^[^ ]*/$o.cpp.o:" "$mk" | head -1 | tr -d :)
    echo "=== $o ($mk $t)"
    make -C $B -f "$mk" "$t" > /tmp/$o.log 2>&1 && echo OK || { rc=1; grep -E "error|Error" /tmp/$o.log | head -n 60; }
  done
  exit $rc
fi

ccache -z || true
export DEB_BUILD_OPTIONS="nocheck parallel=$(nproc)"
dch -l +gxl "S905 (GXL): keep PRIME GEM handles; limitguisize at any mode; subtitle redraw only on change" -D trixie 2>/dev/null || true
dpkg-buildpackage -B -uc -us 2>&1 | tail -n 400
ccache -s || true
mkdir -p $R/out && cp ../kodi-bin_*.deb $R/out/ && ls -la $R/out

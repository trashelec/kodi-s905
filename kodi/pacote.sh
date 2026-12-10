#!/bin/sh
# Packs kodi.bin from a kodi.yml build as $PKG: it sits on top of Debian's own
# kodi-bin (same version, untouched) and swaps only kodi.bin, through
# dpkg-divert, like tvbox-s805-kodi. Removing the package gives Debian's back.
# env: PKG TRIPLET ARCH KODI_DEBIAN KODI_RUN DEB (the kodi-bin .deb) DEPENDS DESC
set -eux
BIN=/usr/lib/$TRIPLET/kodi/kodi.bin
P=$PWD/pkg
rm -rf "$P" kbin
dpkg-deb -x "$DEB" kbin
KBIN_VER=$(dpkg-deb -f "$DEB" Version)
V="21.2+tvbox1~k${KODI_RUN}"

mkdir -p "$P/DEBIAN" "$P$(dirname $BIN)" "$P/usr/share/doc/$PKG"
install -m 0755 "kbin$BIN" "$P$BIN"
cp -a kodi/patches "$P/usr/share/doc/$PKG/"

cat > "$P/DEBIAN/preinst" <<EOF
#!/bin/sh
# $PKG preinst: move Debian's kodi.bin aside, so the patched build takes its place.
set -e
case "\$1" in
install|upgrade)
	dpkg-divert --package $PKG --add --rename --divert "$BIN.debian" "$BIN"
	;;
esac
exit 0
EOF
cat > "$P/DEBIAN/postrm" <<EOF
#!/bin/sh
# $PKG postrm: give Debian's kodi.bin back.
set -e
case "\$1" in
remove|purge|abort-install|abort-upgrade)
	dpkg-divert --package $PKG --remove --rename --divert "$BIN.debian" "$BIN"
	;;
esac
exit 0
EOF
chmod 0755 "$P/DEBIAN/preinst" "$P/DEBIAN/postrm"

cat > "$P/DEBIAN/control" <<EOF
Package: $PKG
Version: $V
Architecture: $ARCH
Maintainer: tvbox-wrapfirst
Depends: kodi (= ${KODI_DEBIAN}), kodi-bin (= ${KODI_DEBIAN})${DEPENDS:+, $DEPENDS}
Description: $DESC
 Debian's Kodi ${KODI_DEBIAN}, untouched, with only kodi.bin replaced (dpkg-divert)
 by a build of the same source plus the patches in /usr/share/doc/$PKG/patches
 (${KBIN_VER}).
EOF

chmod -R u+rwX,go+rX,go-w "$P"
chmod 0755 "$P/DEBIAN" "$P/DEBIAN/preinst" "$P/DEBIAN/postrm"
chmod 0644 "$P/DEBIAN/control"
mkdir -p out
dpkg-deb --root-owner-group -Zxz --build "$P" "out/${PKG}_${V}_${ARCH}.deb"
dpkg-deb -I "out/${PKG}_${V}_${ARCH}.deb"
dpkg-deb -c "out/${PKG}_${V}_${ARCH}.deb"

#!/bin/bash
# Build a minimal boot initramfs for the ICE 4.14 test.
# Usage: make-initrd.sh ROOTFS.squashfs OUTPUT.cpio
# Requires: cpio, a STATIC busybox (apt install busybox-static), root for mknod.
set -e
ROOTFS="${1:?usage: $0 ROOTFS.squashfs OUTPUT.cpio}"
OUT="${2:?usage: $0 ROOTFS.squashfs OUTPUT.cpio}"
BUSYBOX="${BUSYBOX:-/bin/busybox}"
HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP"/{bin,dev,proc,sys,mnt}
cp "$BUSYBOX" "$TMP/bin/busybox"
chmod 755 "$TMP/bin/busybox"
ln -sf busybox "$TMP/bin/sh"
ln -sf busybox "$TMP/bin/mount"
cp "$HERE/init" "$TMP/init"
chmod 755 "$TMP/init"
mknod "$TMP/dev/console" c 5 1
mknod "$TMP/dev/null" c 1 3
mknod "$TMP/dev/loop0" b 7 0
cp "$ROOTFS" "$TMP/rootfs.squashfs"
( cd "$TMP" && find . | cpio -o -H newc > "$OUT" )
ls -l "$OUT"

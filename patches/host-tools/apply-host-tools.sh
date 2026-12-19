#!/bin/sh
# 把 host-tools 的包补丁复制进 Buildroot package 目录，并打上 Buildroot 源树补丁。
# 用法: apply-host-tools.sh /path/to/buildroot
# 需要在 ice-414 的 buildroot/buildroot-local-changes.patch 之后执行。
set -e
ROOT="${1:?usage: $0 /path/to/buildroot}"
HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
cp -a "$HERE/package-patches/." "$ROOT/package/"
# Buildroot source changes (e2fsprogs / vsomeip hooks):
if [ -d "$ROOT/.git" ]; then
  if git -C "$ROOT" apply --reverse --check "$HERE/buildroot/0001-tesla-e2fsprogs-vsomeip-build-hooks.patch" >/dev/null 2>&1; then
    echo "Buildroot hooks already applied, skipping"
  else
    git -C "$ROOT" apply "$HERE/buildroot/0001-tesla-e2fsprogs-vsomeip-build-hooks.patch"
    echo "Applied Buildroot hooks"
  fi
else
  patch -p1 -N -s -d "$ROOT" < "$HERE/buildroot/0001-tesla-e2fsprogs-vsomeip-build-hooks.patch"
  echo "Applied Buildroot hooks"
fi
echo "Host-tools package patches installed under $ROOT/package"

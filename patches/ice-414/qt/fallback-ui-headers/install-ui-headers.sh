#!/bin/sh
# Usage: install-ui-headers.sh /path/to/qt-source-tree
# 把本目录里预生成的 5 个 UI 头复制到 Qt 源码树。
# 用途：0019 号包补丁应已把这些头放进源码；若构建过程又用 uic 重建了它们，
# 可在编译前/失败后运行本脚本再覆盖回来。
set -e
QT="${1:?usage: $0 /path/to/qt-source-tree}"
HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
cd "$HERE"
find . -type f -name 'ui_*.h' | while read -r f; do
  mkdir -p "$QT/$(dirname "$f")"
  cp "$f" "$QT/$f"
  touch "$QT/$f"
  echo "installed $f"
done

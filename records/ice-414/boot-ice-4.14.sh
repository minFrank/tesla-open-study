#!/bin/bash
# 在 WSL2 里用 QEMU 启动随包归档的 4.14 内核 + initramfs。
# initramfs 里包含 rootfs.squashfs，并用 built-in loop+squashfs 挂载、chroot。
set -e
cd "$(dirname "$0")"
exec qemu-system-x86_64 -m 1024 \
  -kernel bzImage \
  -initrd ice-boot.cpio \
  -append "console=ttyS0 rdinit=/init" \
  -nographic -no-reboot

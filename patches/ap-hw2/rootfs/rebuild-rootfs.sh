#!/bin/bash
# 以 root 重跑特斯拉 buildroot 的 rootfs 镜像生成（补设备节点与属主）
set -e
B=/home/builder/buildroot
chown -h -R 0:0 $B/output/target
chmod 644 $B/output/build/buildroot-fs/full_users_table.txt $B/output/build/buildroot-fs/full_devices_table.txt
PATH=$B/output/host/bin:$B/output/host/sbin:$PATH BR2_CONFIG=$B/.config \
  bash $B/support/scripts/mkusers $B/output/build/buildroot-fs/full_users_table.txt $B/output/target >/dev/null
$B/output/host/bin/makedevs -d $B/output/build/buildroot-fs/full_devices_table.txt $B/output/target
mkdir -p $B/output/target/dev
mknod -m 0622 $B/output/target/dev/console c 5 1 2>/dev/null || true
mknod -m 0666 $B/output/target/dev/null c 1 3 2>/dev/null || true
$B/output/host/bin/mksquashfs $B/output/target $B/output/images/rootfs.squashfs \
  -noappend -processors 16 -comp gzip | tail -6
ls -la $B/output/images/rootfs.squashfs

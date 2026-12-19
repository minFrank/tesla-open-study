# ICE 4.14 归档产物

2026-12-15 归档。对应说明见 ../../REPRO.md。

## 启动

依赖：WSL2 + `qemu-system-x86_64`。

```bash
bash /mnt/d/study/ai-jms/tesla-build/out/ice-414/boot-ice-4.14.sh
```

预期关键输出：

```text
Linux (none) 4.14.274-PLK ... x86_64 GNU/Linux
GNU C Library (Buildroot) stable release version 2.28.
OpenSSL 1.1.1a  20 Nov 2018
ICE-USERLAND-OK
reboot: Power down
```

## 文件

- `bzImage`：4.14 内核。
- `rootfs.squashfs`：buildroot 编出的 rootfs（105.9 MB）。
- `ice-boot.cpio`：启动内存盘（static busybox + rootfs + /init；启动用的就是它）。
- `boot.log`：原始启动日志。
- `boot-from-d.log`：用本目录归档产物、从 `/mnt/d` 复测启动的日志。
- `config-ice-4.14`：构建配置。
- `boot-ice-4.14.sh`：QEMU 启动脚本。
- `SHA256SUMS`：校验和。

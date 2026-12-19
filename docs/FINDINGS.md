# 构建结果与技术发现

2026-12-14 至 2026-12-16 的实际构建记录。原始日志在 `records/` 和 `evidence/`。

## 结果总览

| 目标 | 结果 | 产物/记录 |
|---|---|---|
| AP HW3 内核 | 编通；未启动 | `records/hw3-verify-20261216/` |
| AP HW2 内核 + rootfs | 编通；未做内核启动 | `records/ap-hw2/` |
| ICE（Intel 座舱） | 内核 + rootfs 编通；QEMU 跑到 glibc 用户态 | `records/ice-414/`、`docs/REPRO.md` |
| AMD / Info-Ryzen | 未编译 | `records/audit-20261216/` |
| coreboot | 未编译 | — |

## AP HW3

- `teslamotors/linux` 分支 `tesla-4.14-hw3`，commit `31b65cbdc`。
- 宿主：WSL2 Ubuntu，`aarch64-linux-gnu-gcc` 15.2.0。
- 配置：`make ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- defconfig`。
- 编译：`make -j$(nproc) ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- HOSTCFLAGS="-fcommon" KCFLAGS="-Wno-error" Image modules`。
- 关键兼容参数：`HOSTCFLAGS="-fcommon"`、`KCFLAGS="-Wno-error"`；这是适配 GCC 15 与 Linux 4.14。
- 产物：`Image` 19,173,888 B，`vmlinux` 220,277,568 B，318 个 `.ko`。
- `Image` SHA-256：`2170da6e5a28fc506497b0cc30f40634526a70ca565f90225d11cd429255204f`。
- 未在 QEMU 或实车启动。

## AP HW2

- `teslamotors/linux` 的 `tesla-3.18-hw2` 内核与对应 Buildroot 配置。
- 内核构建依赖树外的 `nvgpu-t18x` 等私有同级仓库；补丁改为树内路径后编通。
- 编出 `Image` 17,627,640 B、`rootfs.squashfs` 27,656,192 B、`initramfs.cpio.xz` 1,855,624 B 和 3 个 `.dtb`。
- `rootfs.squashfs` 的原始设备节点/属主不正确；以 root 重跑 `makedevs` 等步骤后，设备节点为 2、属主为 root/www-data。
- 只做 qemu-user 下的 busybox / openssl 用户态验证，未启动内核；QEMU 没有 Tegra186 机器模型。
- 本轮未重新跑一遍完整 clean build；补丁顺序与 rootfs 修复见 `patches/ap-hw2/README.md`，日志为上一轮实际记录。

## ICE（Intel 座舱）

- Buildroot `buildroot-2019.02`（`eb1f78b`）+ Linux `intel-4.14`（`62a96805`）。
- 需要 dbus/capicxx、Qt 4.8.7、Mesa、host-tools 等补丁；补丁在 `patches/ice-414/`、`patches/host-tools/`。
- 编出 `rootfs.squashfs` 105,914,368 B、`bzImage` 4,816,848 B。
- 自制 static busybox initramfs，用 QEMU 启动到 Buildroot glibc 2.28 用户态；见 `evidence/ice-414-boot.log`。
- 公开仓库缺 `libheci`，且 `ice-mrb` 没有可用的 Tesla init/UI；因此不是官方 initramfs / 完整车机系统。

## AMD / Info-Ryzen

- `buildroot-2021.02` 存在 `mcu-infoz` / `mcu-infozr` 配置，`linux` 的 `amd-5.4` 分支有对应的 `infoz` x86 defconfig；配置启用了 AMD 平台，关闭 Intel CPU 支持并启用 AMDGPU。
- 这只能证明公开分支中有 AMD 座舱平台线索，不能证明 `mcu-infoz` 就是官方所称的 Info-Ryzen/MCU3。
- 本轮未编译、未启动 AMD 座舱 rootfs。

## coreboot

- 公开分支：`tesla-4.6-hw3`、`tesla-4.12-amd`。
- 未做板级编译和运行。

## 外部项目

- `vehicle-command`（`c5bdbc3`）：主机侧 Go 构建通过；未连接实车。
- `liblithium`（`7ab14d2`）：主机侧 Rust 构建通过；未做签名校验测试。

## 产物未入库

完整源码压缩包、内核/rootfs/initramfs 等大文件不在仓库中；大小与 SHA-256 信息来源见 `records/*/SHA256SUMS`、`records/ice-414/README.md` 和 `docs/REPRO.md`。

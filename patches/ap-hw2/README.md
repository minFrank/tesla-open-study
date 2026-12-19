# AP HW2（aarch64）构建材料：内核私有路径补丁 + rootfs 设备节点修复

日期：2026-12-15

对应：

- `teslamotors/buildroot` 分支 `buildroot-2019.02`，HEAD `eb1f78b`
- `teslamotors/linux` 提交 `ea93e1a541bbcefa644348b685a6c067a509c63e`（3.18.123，`ap-hw2`）
- Buildroot 配置：`ap-hw2_defconfig`；嵌套 initramfs：`ap-hw2i_defconfig`（两者在 Tesla buildroot 仓库里，受 Git 跟踪）

本包是 AP HW2 这条线里不属于 host 工具的剩余补丁/脚本；与 `patches/ice-414/`、`patches/host-tools/` 配套。

## 1. 内容

- `configs/ap-hw2.config`
  - 本次 AP 构建所用 `.config` 的快照（原位置 `/home/builder/buildroot/.config`）。
  - 其中 `BR2_DEFCONFIG="/home/builder/buildroot/configs/ap-hw2_defconfig"` 是绝对路径；换位置重编时改成你的路径/用 defconfig。
  - 原构建把 `.config` 放在 buildroot 根目录（不是 `output/.config`）；新开 O= 目录时把它复制到 `<O>/.config` 即可作为起点。
- `kernel-3.18/0001-tegra-in-tree-paths.patch`
  - 3.18.123 内核源码补丁，共改 11 个文件：`scripts/Kbuild.include` 的 `tegra-path` 计算，以及 `drivers/gpu`、`drivers/gpu/host1x`、`drivers/gpu/drm/tegra`、`drivers/gpu/nvgpu`、`drivers/media/platform/tegra/vi`、`drivers/video/tegra`、`drivers/video/tegra/host`、`drivers/video/tegra/nvmap`、`sound/soc/tegra-alt/Makefile.t18x` 中对 `tegra-path`/`tegra-base-kernel-path` 的调用。
  - 目的：在 **不提供** `nvgpu-t18x`、`nvhost-t18x`、`nvmap-t18x`、`display`、`t18x` 等私有同级仓库时，仍让 `ap-hw2` 能编过内核。
  - 源码 tarball：`output/dl/linux/linux-ea93e1a541bbcefa644348b685a6c067a509c63e.tar.gz`，sha256 `c28df2ce0e5c8075454c41935848ee809dc57ac7c8a0432049aea7902d1c40e1`。
  - **不要**放进 `BR2_LINUX_KERNEL_PATCH`：它也会作用于 linux-headers，而这里的 headers 是 4.14.109（内核是 3.18.123），版本不同。按 ICE 的做法，在 kernel 源码解压后手动打：
    ```bash
    cd /home/builder/buildroot/output/build/linux-ea93e1a541bbcefa644348b685a6c067a509c63e
    patch -p1 < /mnt/d/study/ai-jms/tesla-build/patches/ap-hw2/kernel-3.18/0001-tegra-in-tree-paths.patch
    ```
  - 这个补丁只针对 **AP HW2 buildroot 的 3.18.123 内核**；HW3 的 standalone 4.14 内核没有使用这个补丁。
- `rootfs/rebuild-rootfs.sh`（以及 Windows 入口 `rootfs/rebuild-rootfs.ps1`）
  - 以 root 重跑 `mkusers`、`makedevs`、手工建 `/dev/console` 和 `/dev/null`，再 `mksquashfs`。
  - 背景：Buildroot 的 fakeroot 步骤会生成无设备节点/属主为 builder 的 rootfs；该脚本把设备节点和 root/www-data 属主补回。
  - 脚本按原布局写死：`B=/home/builder/buildroot`、输入输出用 `$B/output`、`BR2_CONFIG=$B/.config`；换 `O=` 或配置位置时这三处都要改。每次 buildroot `make` 重新生成镜像后要再跑一次。

## 2. 应用顺序（AP HW2 clean build）

1. 应用 `../ice-414/buildroot/buildroot-local-changes.patch`（Buildroot 源树基础补丁）。
2. 运行 `../host-tools/apply-host-tools.sh <buildroot>`。
3. 把 `configs/ap-hw2.config` 作为 `<O>/.config`（或按 `ap-hw2_defconfig` 起步）。
4. 先让 buildroot 把内核源码解压出来（例如 `make O=<O> linux-extract`），在 `linux-ea93.../` 里打 `kernel-3.18/0001-...patch`，再继续构建。
5. 构建完成后，以 root 运行 `rootfs/rebuild-rootfs.sh`，补设备节点/属主并重压 `rootfs.squashfs`。
6. 产物形态见 `out/ap-hw2/`。

## 3. 验证情况

- `kernel-3.18/0001-...patch`：已在 clean 的 3.18.123 源码树上 `patch -p1 --dry-run` 通过并实际应用验证。
- `rebuild-rootfs.sh`：之前已实际跑过；当前 `out/ap-hw2/rootfs.squashfs` 里 `/dev/console`、`/dev/null` 存在且属 root。
- AP 构建产物：`ap-hw2` buildroot 最终编出 `Image`、`rootfs.squashfs`、`initramfs.cpio.xz`、3 个 dtb；最终构建日志 9640 行、`Error/No rule` 0。
- `qemu-user` 运行 HW2 rootfs 的日志在 `out/ap-hw2/hw2-user-run.log`：busybox 1.29.3、OpenSSL 1.1.1a 能跑。
- **没有做 boot 验证**：QEMU arm64 没有 Tegra186 机器模型，只能真机/专用模拟器。
- **没有在本轮重新做完整 clean build**（全量需要数小时）；host 工具级补丁已由 host-tools 覆盖。

## 4. 仍未做

- AP HW3 的 rootfs（目前 HW3 只有 standalone 4.14 内核，rootfs 未编）。
- 完整 clean build 的一键/实际复跑验证。
- AP 在真机/可用 Tegra186 模拟器上的启动验证。

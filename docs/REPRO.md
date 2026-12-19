# 特斯拉 ICE x86（Linux 4.14）复现说明

更新：2026-12-15
范围：`tesla-build` 里 2026-12-15 下午 ICE x86 这一轮（buildroot 2019.02 + intel-4.14 + QEMU 启动验证）。
相关文章材料：`ep02/COMPILE-FINDINGS.md` 第九节、`ep02/STATUS.md`、`ep02/evidence/ice-414-boot.log`。
AP HW2 的补丁/脚本/产物另见 `patches/ap-hw2/` 与 `out/ap-hw2/`。

---

## 1. 最快复现：直接启动归档产物（已验证）

不重编，直接启动归档的内核和内存盘：

**依赖**：WSL2 里装了 `qemu-system-x86_64`（当前实测：QEMU 10.2.1）。
若没有：`sudo apt update && sudo apt install -y qemu-system-x86`。

**从 Windows 侧执行**：

```powershell
wsl -e bash /mnt/d/study/ai-jms/tesla-build/out/ice-414/boot-ice-4.14.sh
```

（已进入 WSL 的话：`bash /mnt/d/study/ai-jms/tesla-build/out/ice-414/boot-ice-4.14.sh`）

**预期关键输出**（约 3 秒后自动 poweroff，QEMU 退出并回到 shell）：

```text
=== ICE initrd: mounting Tesla rootfs via loop ===
=== Tesla buildroot (glibc) userspace on this kernel ===
Linux (none) 4.14.274-PLK ... x86_64 GNU/Linux
GNU C Library (Buildroot) stable release version 2.28.
OpenSSL 1.1.1a  20 Nov 2018
ICE-USERLAND-OK
=== boot test complete ===
[   ...] reboot: Power down
```

**这些文件在 `out/ice-414/`**：

| 文件 | 大小 | SHA-256 |
|---|---|---|
| `bzImage` | 4,816,848 B | `7d9fe8c7f4579c119ef0421d567eae0cb7869d5bfe9ddf83074e2f484bd10a8c` |
| `rootfs.squashfs` | 105,914,368 B | `f081175ded20dfffa99470c2684cdd9587ecfa2d1887ed2e9d993440fdb94bb1` |
| `ice-boot.cpio` | 108,107,776 B | `6e113174f25227cc4f2becb57cec57cee24abd2f575ce123ac46f9221faf7d88` |
| `config-ice-4.14` | 140,681 B | `5d6177186340ef6a1666477b4b1dc7debcb8682ceefb17f9f10ab62853763ab3` |

`ice-boot.cpio` 里已包含 `rootfs.squashfs`（内容来自 `output-ice/images` 同一份）；目录里单独放的 `rootfs.squashfs` 用于检查。`boot.log` 是原始启动日志。`SHA256SUMS` 可校验。

### 启动到哪一层（别误读）

- 内核启动成功，`uname` 显示 `4.14.274-PLK`。
- `/init` 用内核 built-in 的 `loop` + `squashfs` 挂载 rootfs，`chroot` 后运行 **buildroot 编出的 glibc 用户态**（`busybox` 1.29.3、`libc.so.6 --version` 显示 glibc 2.28、`openssl 1.1.1a`）。
- **不是**Tesla 官方 initramfs（公开仓库缺 `libheci`）；**不是** Tesla 车机 UI/init（未开源）。
- rootfs 是 `BR2_INIT_NONE` 配置，虽带 `/sbin/init → runit-init` 与 `/etc/runit/{1,2,3}`，但缺 `/etc/init.d/rcS`、`/service` 为空，不能直接当根文件系统起系统。
- `mksquashfs` 统计：5468 files、**0 个设备节点**、uid/gid=builder(1000)。所以这里靠的是自制 initramfs + chroot，而不是完整系统启动。

---

## 2. 版本

| 项 | 值 |
|---|---|
| Host | WSL2，Ubuntu 26.04.1 LTS，Linux 6.18.58.1-microsoft-standard-WSL2 |
| Host 工具链 | `/usr/bin/gcc → gcc-12`（12.5.0）、GNU Make 4.4.1、glibc 2.43、Python 3.14.4 |
| Buildroot | `teslamotors/buildroot` 分支 `buildroot-2019.02`，HEAD `eb1f78b`（2020-01-07） |
| 内核 | `teslamotors/linux` 提交 `62a96805af3ed184d57681e3abf438476f5d6c5f`（intel-4.14；显示 `4.14.274-PLK`） |
| Qt | `teslamotors/qt` 提交 `b9f26c8a332fb5c82a705a51acf026feaac99c3d`（Qt 4.8.7） |
| dbus / capicxx | dbus 1.12.10 + capicxx-dbus-runtime 3.1.5 |
| Mesa | 18.3.3 |
| 目标用户态 | buildroot gcc 7.4 / glibc 2.28 |
| QEMU | 10.2.1（`qemu-system-x86_64`） |

---

## 3. 源码级材料

- **`patches/ice-414/`**：这一轮的源码补丁、配置、启动内存盘脚本。逐项说明见 `patches/ice-414/README.md`。
- **`patches/host-tools/`**：之前只在 WSL 构建树里的 host 工具兼容补丁（AP/ICE 共用，含 package 补丁、Buildroot hook 和应用脚本）。详见 `patches/host-tools/README.md`。
- **`patches/ap-hw2/`**：AP HW2 的 Buildroot 配置、3.18 内核私有同级仓库路径补丁、rootfs 设备节点/属主修复脚本；产物在 `out/ap-hw2/`。详见 `patches/ap-hw2/README.md`。
- 关键点：
  - Buildroot 源树的 10 个文件改动（host flags、下载缓存、hash、fakeroot/mknod 跳过、zip 本地源等）；
  - dbus 1.12.10 的 capicxx 扩展 API 补丁（核心是 capicxx 自带的 3 个必需补丁 + 1 处适配）；
  - Qt：`qfiledialog.cpp` 成员名、`Translator::load` 的 Q_FOREACH、预生成的 6 个 Ui 头；
  - Mesa：去掉 GLES2 `gl2ext.h` 里重复的 `GLdouble` typedef；
  - Linux 4.14：host OpenSSL 与 objtool host libzstd 两处；
  - ICE initramfs 的 `/init` 与生成脚本。
- 内核从 2019.02 默认的 intel-4.1（`0c9640bb`）换成 intel-4.14（`62a96805`）：改 `.config` 里 `BR2_LINUX_KERNEL_CUSTOM_REPO_VERSION` 与 `BR2_LINUX_KERNEL_VERSION` 两行。

### 还没收进包里的

host 工具兼容补丁已导出到 `patches/host-tools/`；AP HW2 的内核私有路径补丁、配置、rootfs 设备节点/属主修复脚本和产物已导出到 `patches/ap-hw2/`、`out/ap-hw2/`。仍未包含：

- AP HW3 rootfs、HW2.5、HW4 等未构建部分；
- 一次完整的 clean buildroot 重建验证（当前只做了补丁级/局部行为级验证）。

当前保留的构建树（**请勿删除或 `make clean`**）：

- `/home/builder/buildroot`（buildroot 源树，2019.02）
- `/home/builder/buildroot/output`（AP HW2，21 GB）
- `/home/builder/buildroot/output-ice`（ICE，24 GB）
- `/home/builder/ice-4.1-bzImage`、`ice-4.14-bzImage`、`ice-rootfs.squashfs`、`ice-boot.cpio`
- `/home/builder/ice-414-boot.log`（原始启动日志）

---

## 4. 重新生成内存盘

```bash
cd /mnt/d/study/ai-jms/tesla-build/patches/ice-414/initrd
./make-initrd.sh /mnt/d/study/ai-jms/tesla-build/out/ice-414/rootfs.squashfs /tmp/ice-boot.cpio
```

脚本需要 root 来 `mknod`；用 static busybox（`apt install busybox-static`；找不到时设置 `BUSYBOX=...`）。

已实测：用此脚本重新生成的 initrd + 归档 `bzImage` 能再次启动并输出 `ICE-USERLAND-OK`。

---

## 5. 已知边界

1. 官方 ICE initramfs 仍缺 `libheci`（公开仓库没有这个包）。
2. Tesla 的车机 init / UI 不公开。
3. 内核 4.14 的 `ATA_PIIX` / `BLK_DEV_SD` 是模块，本次没装进 rootfs；启动靠 built-in 的 loop + squashfs。
4. rootfs 的 `runit-init` 缺 `rcS` / service，无法当根文件系统独立起系统。
5. host 工具兼容补丁与 AP HW2 的非 host 材料均已导出，但没有跑过完整 clean rebuild 验证（见 §3）。
6. 本包不包含 AP HW3 rootfs；AP HW2 的内核补丁、rootfs 脚本与产物在 `patches/ap-hw2/`、`out/ap-hw2/`。
7. 归档 rootfs 是在把 `.config` 切换到 4.14 之前用同一 buildroot 树编出的（`ice-mrb`，glibc 已按 headers 4.14 构建）；之后只重编了内核，没有把 4.14 的模块装进 rootfs。

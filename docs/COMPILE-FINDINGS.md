# 特斯拉开源编译实测 · 一手发现（ep02 进稿素材）

> 2026-12-14 一手实测。不发任何公开仓库，仅落盘备稿。
> 判据分档：实测 ✅ / 推断 🟡 / 不知道 ❌。

## 一、核心结论
「普通人能不能编特斯拉开源内核」= **能**。
- `teslamotors/linux`（tesla-4.14-hw3，Linux 4.14）在 WSL2 Ubuntu + `aarch64-linux-gnu-gcc` 15.2 交叉编译下**编通**。
- 产物：`arch/arm64/boot/Image` **18.29MB** + `vmlinux` 210MB + **318 个内核模块 .ko**。
- 门槛是**软的**（软件/环境），不是硬件（5700G / 27.9G 内存 / 338G 磁盘绰绰有余）。

## 二、编了什么 / 没编什么
| 组件 | 结果 | 说明 |
|---|---|---|
| `teslamotors/linux` 内核 | ✅ 编通 | Image 18.29MB + vmlinux + 318 .ko |
| `teslamotors/buildroot`（用户态 rootfs）| ❌ 未出 | 卡 host-zip（见四）|
| 内核 defconfig 外的模块 | ❌ 没编 | `make defconfig` 只编默认那套 |
| 特斯拉专有（Autopilot / 车机 OS）| ❌ 永远编不了 | 特斯拉官方声明仓库只含内核+buildroot，不含专有应用 |

## 三、内核编译的坑（一手报错）
1. **WSL 装机**：NAT 访问不了宿主 localhost 代理、OOBE 卡死 → `.wslconfig` 切 `networkingMode=mirrored`。
2. **clone**：NTFS 大小写不敏感「路径冲突」警告（case-sensitive 源码撞）。
3. **`multiple definition of 'yylloc'`**（GCC 15 默认 `-fno-common` vs 内核 4.14）→ `HOSTCFLAGS='-fcommon'`。
4. **`cc1: all warnings being treated as errors`**（GCC 15 属性告警 + `-Werror`）→ `KCFLAGS='-Wno-error'`。
> ⚠️ 这两条直接打脸市面 AI 水文「裸 make 就行」——实测要 2 个 GCC 兼容 workaround。

## 四、buildroot 卡点（未出 rootfs）
1. **缺宿主工具**：cpio / python / unzip / bc（Ubuntu 要装）；`python` 命令缺 → `python-is-python3`。
2. **不许 root 编**：`you should not run configure as root` → 建 builder 用户。
3. **NTFS 无 POSIX 权限**：buildroot 不能在 `/mnt/d` 编 → 拷到 `/home/builder`（ext4）。
4. **chmod `Operation not permitted`**（install-man）：真因 = `cp -a` 从 NTFS 带来 root 属主文件，builder chmod 非属主 = EPERM；`chown -R` + install-sh `chmod→true` **修好了这一关**。
5. **host-zip `install-exec-am` 缺失**（老 automake vs 新 make）→ 手工补规则。
6. **zip-1.20 源码死链**：FTP 挂、HTTPS 镜像（fossies/osuosl/gentoo/kernel.org/Debian pool/snapshot/launchpad/GitHub）全返回反爬假 HTML；最后走 **apt 官方源拿 zip 3.0** 才拿到真源。
7. **zip 自己编出来了**：`make -f unix/Makefile generic` 出 Zip 3.0 二进制，装进 `host/bin/zip`。
8. **buildroot 强制重解压绕不过**：`ZIP_EXTRACT_CMDS` no-op / stamp / `make -o` / pkg-generic `$(EXTRACT)→true` 四种绕法全无效，它硬要跑 `gzip -d`。

## 五、GitHub 社区反馈核对
仓库 `teslamotors/buildroot`（800★，2023-09 停更归档，**Issues 功能关闭 `has_issues:false`**）。
- 同类问题（老 buildroot 对新工具链）社区**有报**：gcc `libc_name_p redeclared`、protobuf3 `wrong sha256 hash`、metis `MAKEFLAGS`。
- 但**我踩的具体点没人报**：`chmod EPERM`（install-man）+ host-zip 强制重解压。
- **不是同一个具体 bug**，只是根因类别相同（老软件 + 新环境不兼容）。

## 六、文章可用的稀缺点
1. **「make 就行」不是通用结论**：ARM 交叉编译 + GCC 15 下要 2 个兼容补丁（`-fcommon`/`-Wno-error`）才编通；换匹配的旧工具链或许直接 make 能过——结论取决于工具链，别一概而论。
2. **「开源到底开到哪一层」实证**：内核/buildroot 开了，Autopilot/车机 OS 没开（特斯拉原话）。
3. **软件供应链老化**：2008 年的 zip 1.20 源码死链、buildroot 2023 停更归档、社区只零星修——特斯拉开源的维护现状。


---

## 七、buildroot 续编结果（2026-12-15，WSL2）

> 续 ep02 二节：当时「用户态 rootfs 未出，卡 host-zip」。这一轮接着编，编出了 rootfs。

### 产出（output/images/）

| 文件 | 大小 | 说明 |
| --- | --- | --- |
| rootfs.squashfs | 27.6 MB | **第一份用户态 rootfs 镜像**（此前没有） |
| Image | 17.6 MB | AP 内核镜像 |
| initramfs.cpio.xz | 1.86 MB | 启动内存盘 |
| tegra186-tesla-das-hw20-rev-c.dtb / hw25a / hw25b | ~109 KB 各 | 设备树 |

最后一次构建日志 `/home/builder/br30.log`：9640 行，`Error/No rule` 计数 0。

### 补齐这条线必须的修补（全部已在构建树里落地）

1. metis 5.1.0 源站 404 → Debian 源 dfsg 版转 gzip
2. ap-google-breakpad 哈希变 → 更新 hash
3. 宿主 gcc 15 兼容：装 gcc-12，`/usr/bin/gcc` 指向 12；host CFLAGS 加 `-fcommon`；gawk/perl/cmake 的 C++ 兼容
4. glibc 2.28 × make 4.4 卡在 stdio-common → 去掉 errlist `*.d` 依赖（BZ #31330 思路）
5. m4 `SIGSTKSZ` 预处理比较 → 改条件
6. fakeroot `_STAT_VER` 未声明 → 补定义
7. e2fsprogs MKDIR_P 相对路径 + 缺目录 → 预建目录
8. 嵌套 initramfs 构建（ap-hw2i，musl）里 fakeroot/m4/gcc 5.5 C++17 问题 → 分别处理
9. **Tesla 构建胶水依赖私有同级仓库**（`nvgpu-t18x`、`nvhost-t18x`、`nvmap-t18x`、`display`、`t18x`）→ 把 `scripts/Kbuild.include` 的 tegra-path 及 6 个 Makefile、sound tegra-alt 的 tegra-base-kernel-path 全部改为树内路径，才编过内核

### 必须记住的代价（不是「编通=可用」）

- **设备节点为 0**：fakeroot 1.20 在 glibc 2.39 下拦不住 mknod；`cpio.mk` 的 mknod 与 fs/common.mk 的 makedevs 行被跳过。
- squashfs 里 uid/gid 显示为 **builder(1000)**，不是 root（fakeroot 的 chown 也没生效）。
- **没有做启动验证**：未在 QEMU/真机上试这个 rootfs + 内核。
- **defconfig 外的模块**仍未编。
- 全程没有合入上游，是本地构建树打补丁；要复现必须按上面清单重打。

### 一句话

「buildroot 编不出来」的旧结论要改成：**能编出 rootfs 镜像，但要打 9 类补丁；而且由于宿主环境（glibc 2.39 / Rust coreutils），rootfs 的设备节点与属主还没修好，离可启动还差一步。**


### 七·补（2026-12-15 07:45）设备节点与属主已修

- 以 root 重跑 rootfs 生成：`mkusers`（补 dbus/sshd/input 用户组）+ `makedevs`（应用权限表）+ 手工建 `/dev/console`（c 5 1）、`/dev/null`（c 1 3）
- 重压 rootfs.squashfs：**device nodes 2**，uid/gid = root(0) 与 www-data(33)，文件 1734 个
- 注意：buildroot 自带的 fakeroot 步骤仍会在下次 `make` 时把它改回「无设备节点/属主 builder」；要复现得按上面步骤用 root 重跑
- 内核模式：这份 buildroot 内核 config **没开 CONFIG_MODULES**（`CONFIG_MODULES=` 不存在），所以 rootfs 里 0 个 .ko 是配置决定，不是漏装

- 以后每次 make 出镜像后，以 root 运行 `/home/builder/rebuild-rootfs.sh`（Windows 侧入口 `D:\study\ai-jms\tesla-build\rebuild-rootfs.ps1`）即可把设备节点与属主补回来；脚本已实测可跑。
- 复现材料：`tesla-build/patches/ap-hw2/`（AP 配置、3.18 内核私有路径补丁、rootfs 脚本）、`tesla-build/out/ap-hw2/`（Image / rootfs / initramfs / dtb / build.log / qemu-user 日志）。

- 启动验证：装了 qemu-system-arm（qemu-system-aarch64），`-M help` 无 Tegra 机器模型（仅 gb200nvl-bmc 等 BMC 机型）；模拟器这条路走不通，需真机。


---

## 八、x86（ICE）补充尝试（2026-12-15）

> 继 HW3 内核、HW2 buildroot 之后，又试了座舱 ICE 的 x86 路线。

### 结果：官方 x86 内核能编、能在 QEMU 启动；完整用户态系统拼不出来

- 配置：`make O=output-ice ice-mrb_defconfig`（buildroot 2019.02 分支，x86_64；内核为 `teslamotors/linux` 的 `intel-4.1`，提交 0c9640bb）。
- 内核：`output-ice/build/linux-0c9640bb…/arch/x86/boot/bzImage`（3,426,496 字节）。
- QEMU 启动命令：
  `qemu-system-x86_64 -m 1024 -kernel bzImage -initrd ice-initrd2.cpio -append "console=ttyS0 rdinit=/init" -nographic -no-reboot`
- 启动输出（日志已存 `/home/builder/ice-boot.log`，并复制到 `ep02/evidence/ice-boot.log`）：
  - `Linux version 4.1.49-gvt-PLK (builder@…) (gcc version 7.4.0 (Buildroot 2019.02.1-…) ) #2 SMP PREEMPT`
  - 自制的 static busybox 内存盘启动成功：`=== ICE userspace: boot OK ===`，`uname -a` 显示 `Linux (none) 4.1.49-gvt-PLK … x86_64`，随后 reboot 正常。
- 不带 initrd 时内核能跑到「挂 rootfs」这一步，之后因没有 root 设备 panic——属于预期。

### 四个硬缺口（都不是环境问题）

1. **libheci 缺包**：`tesla-verity` 的 ICE_MRB 选项 `select BR2_PACKAGE_LIBHECI`，但 2019.02 / 2021.02 / buildroot-ap 三个公开分支都没有 `package/libheci`（raw URL 均 404）→ 官方 `ice-mrbi` initramfs 无法构建。临时绕过：在 `output-ice/.config` 关闭 `BR2_LINUX_KERNEL_EXT_INITRAMFS`（记录在案，不是源码修复）。
2. **glibc 与内核不配对**：buildroot 的 glibc 用 `--enable-kernel=$(BR2_TOOLCHAIN_HEADERS_AT_LEAST)`，此配置 headers=4.14、内核=4.1 → 官方 buildroot 用户态在 QEMU 里报 `FATAL: kernel too old`。2021.02 分支 ICE 已改用 intel-4.14。
3. **capicxx-dbus-runtime 3.1.5 要 dbus 新 API**：需要 `dbus_connection_send_with_reply_set_notify`，公开的 dbus 1.12.10 里没有（package 里也没有补丁）→ 完整 rootfs 构建卡住。
4. **没有 init**：`ice-mrb` 配置 `BR2_INIT_NONE=y`；真正的 init/UI 等 Tesla 用户态不在公开仓库。

### 这一路修掉的构建问题（x86 buildroot）

- 下载/缓存：预置 linux-4.14.109、glibc、openssl、attr、cairo、vsomeip、capicxx、tesla-grep、tesla-bash、tesla-which、tesla-avb-boost、python 2/3、ca-certificates、libpng、fontconfig、libdrm、libpciaccess、util-macros、xcb-proto、xorgproto 等；复用 AP 的 git 缓存（linux/qt/yavta/breakpad）。
- 宿主环境：host-cmake 缺 `<limits>`、host-m4 `SIGSTKSZ`、host-fakeroot `_STAT_VER`、host-python 2/3 的 `sinpi` 冲突、host-glib2 `-Werror=format-overflow`、host-ninja 的 `pipes`/CRLF、host-grpc `gettid`、host-meson 因 uuid→ctypes 段错误、e2fsprogs `MKDIR_P`、glibc `gnu/Makefile` 的 stdio-common 卡死、gstreamer glib-mkenums 的 `\#include` 等。
- 这些都在本地构建树里打补丁；没有合入上游。

### 一句话

**x86 路线把「内核能跑」补上了（并且是 QEMU 里实测）；但「完整的特斯拉系统」仍然拼不出来。和 AP 一样，边界是缺私有组件，不是缺编译技巧。**

---

## 九、ICE 续编成功：rootfs 编出，换 4.14 内核后用户态在 QEMU 跑起来（2026-12-15 下午）

> 接第八节。第 2 个缺口（内核/glibc 不配对）和第 3 个缺口（dbus API）已经绕过；第 1 个（libheci）和第 4 个（没有 init）仍在。

### 1. dbus 补丁：用 capicxx 自带的 4 个补丁

- capicxx-dbus-runtime 3.1.5 的源码目录自带 `src/dbus-patches/` 4 个 libdbus 补丁：
  - `capi-dbus-add-send-with-reply-set-notify.patch`（要）
  - `capi-dbus-add-support-for-custom-marshalling.patch`（要；其中 dbus-string.h 一 hunk 因 1.12.10 已有该宏而不适用）
  - `capi-dbus-block-acquire-io-path-on-send.patch`（要）
  - `capi-dbus-correct-dbus-connection-block-pending-call.patch`（1.12.10 已含，跳过）
- 适配：补丁引用的 `_dbus_check_is_valid_signature` 在 1.12.10 已无此函数 → 改用 `dbus_signature_validate(signature, NULL)`。
- 结果：`dbus-rebuild` rc=0，`capicxx-dbus-runtime-rebuild` rc=0。**不是缺私有包，是公开 package 少打了一个自带的库补丁。**

### 2. Qt 4.8.7 的构建补丁（都要，不修就到不了 rootfs）

- 构建里 `uic` 生成的 Ui 成员名是**按类名**（QPushButton→pushButton 等），但 Qt 自己的 cpp 用**对象名**（backButton 等）：`qfiledialog.cpp` 175 处、`qprintdialog_unix.cpp` 用到的 4 个 Ui、WebKit `tests/hybridPixmap` 的 Ui 都不匹配。
  - 对比过 `driver.cpp / ui4.cpp / uic.cpp / ui4.h / main.cpp` 与上游 Qt 4.8，无差异；**这更像旧 Qt 在新宿主工具链上的兼容问题，根因未定**，不能当成「特斯拉源码不全」的证据。
  - `qfiledialog.cpp`：把 `qFileDialogUi->旧名` 换成生成名。
  - `ui_qprintwidget.h / ui_qprintpropertieswidget.h / ui_qprintsettingsoutput.h / ui_qpagesetupwidget.h`（以及 WebKit `ui_widget.h`）：在生成的 Ui 类里补旧对象的别名成员，并在 setupUi 里赋值。
  - 这些修改在**生成的 ui_*.h** 里（不是 `.ui`）；clean 重编会丢，所以补丁包用 `0019-tesla-pre-generated-ui-headers.patch` 把它们带进去，另用 `fallback-ui-headers/install-ui-headers.sh` 兜底。
- `GLES2/gl2ext.h`（目标 sysroot 里）对 `GLdouble` 的重复 typedef 与 Qt4 的 `qgl.h` 冲突 → 删除 gl2ext.h 里的那行 `typedef double GLdouble;`。
- `lrelease` 的 `Translator::load` 里 `Q_FOREACH` 只遍历到第一个元素 → 改为下标循环；改完 `lrelease assistant_cs.ts` 能正常生成 `.qm`。
- 之后 Qt 全量编过；buildroot 继续走到了 rootfs.squashfs。

### 3. 产物

| 文件 | 大小 | 说明 |
|---|---|---|
| output-ice/images/rootfs.squashfs | 105,914,368 B | 补 dbus/Qt 等构建补丁后编出（用 2019.02 ice-mrb 目标） |
| output-ice/images/bzImage | 4,816,848 B | 换成 intel-4.14（提交 62a96805）后的内核 |
| /home/builder/ice-4.1-bzImage | 3,426,496 B | 旧 4.1 内核备份（QEMU 启动过） |

### 4. 内核换 intel-4.14

- 配置：`BR2_LINUX_KERNEL_*_VERSION` 从 `0c9640bb`（intel-4.1）改为 `62a96805`（intel-4.14）；defconfig 仍是 `ice-mrb`。
- 生成：`Linux version 4.14.274-PLK #1 SMP PREEMPT`，`uname -m` = x86_64。
- 4.14 内核构建时补的宿主坑（环境问题，不是特斯拉源码问题）：
  1. objtool 需要 `libelf-dev`（apt 安装）。
  2. `scripts/Makefile` 的 `CRYPTO_LIBS/CFLAGS` 用 pkg-config，但 buildroot 的 pkg-config wrapper 指向 target sysroot（拿到的是目标 libcrypto/libc 路径）→ 改为 host 的 `-lcrypto`（host/include、host/lib 由 HOSTCC 带入）。
  3. objtool 连 `-lelf` 时又用到了 host 里的旧 libzstd 1.3.5，缺 `ZSTD_compressStream2` → 在 objtool 的 Makefile 里显式连系统 `/usr/lib/x86_64-linux-gnu/libzstd.so`。
- 4.1 的旧 bzImage 保留；4.14 的 bzImage 在 images 里。

### 5. QEMU 实测：4.14 内核 + Tesla buildroot 的 glibc 用户态

- 自制 initramfs：static busybox + 105.9MB rootfs.squashfs + `/init`；内核的 `BLK_DEV_LOOP` 和 `SQUASHFS` 都是 built-in，所以不用 ATA 模块（4.14 defconfig 里 ATA/SD 是模块）。
- 启动命令：
  `qemu-system-x86_64 -m 1024 -kernel bzImage -initrd /home/builder/ice-boot.cpio -append "console=ttyS0 rdinit=/init" -nographic -no-reboot`
- 实测输出（日志 `/home/builder/ice-414-boot.log`，复制到 `ep02/evidence/ice-414-boot.log`）：
  - `Linux (none) 4.14.274-PLK #1 SMP PREEMPT ... x86_64 GNU/Linux`
  - `GNU C Library (Buildroot) stable release version 2.28.`
  - `OpenSSL 1.1.1a  20 Nov 2018`
  - `ICE-USERLAND-OK`，随后正常 `Power down`
- 这证明：**Tesla 2019.02 的 ice-mrb buildroot 编出的 glibc 用户态，能在同一仓库 intel-4.14 的内核上跑**（QEMU 里，外加自制 initramfs）。
- 仍不等于：Tesla 的官方 initramfs（缺 libheci）、Tesla 车机 UI / init（不公开）、完整整车体验。
- 复现材料：`tesla-build/patches/ice-414/`（补丁+配置+initrd 脚本）、`tesla-build/patches/host-tools/`（host 工具兼容补丁）、`tesla-build/patches/ap-hw2/`（AP HW2 配置/内核补丁/rootfs 脚本）、`tesla-build/out/ice-414/`、`tesla-build/out/ap-hw2/`、`tesla-build/REPRO.md`；归档产物的 QEMU 启动已从 D 盘复测。
- 这份 rootfs 的 mksquashfs 统计：5468 files / **device nodes 0** / uid=gid=builder(1000)；`BR2_INIT_NONE=y`。rootfs 里虽有 `/sbin/init → /sbin/runit-init` 和 `/etc/runit/{1,2,3}`，但 `/etc/init.d/rcS` 不存在、`/service` 为空，这个 init 不完整、起不来；4.14 内核的 ATA/SD 模块也没装进 rootfs（`BR2_LINUX_KERNEL_INSTALL_TARGET` 未开）。它不是能直接 `root=` 启动的完整 Tesla 系统；本次靠自定义 initramfs（built-in loop + squashfs）+ chroot 验证。

### 6. 一句话

**ICE 这条线从「只有内核能跑」推进到了「内核 + buildroot 用户态能在 QEMU 跑」；但仍要你自己补 initramfs，官方 initramfs 和 Tesla UI 都不在公开源码里。**

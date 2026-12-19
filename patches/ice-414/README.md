# ICE 4.14 补丁包（buildroot-2019.02）

日期：2026-12-15
对应构建：WSL2（Ubuntu 26.04.1、gcc 12.5、make 4.4.1、glibc 2.43、Python 3.14.4）

这包里是让 ICE x86 从「内核能跑」推进到「内核 + buildroot glibc 用户态能在 QEMU 跑」这一轮用到的**源码级补丁**、配置和启动内存盘脚本。

> **先读这条**：本包已把这一轮的源码补丁、配置和启动材料固化了；更早的 host 工具兼容补丁已另存到 `patches/host-tools/`（AP/ICE 共用，包含全部 package 级补丁和构建所需的 Buildroot hook）。两份合计覆盖已识别的主机工具级修补，但仍**不是**一条命令的 clean 重编脚本：还需要按顺序应用、准备宿主依赖，且没有跑过完整 clean rebuild 验证；AP HW2 的内核私有路径补丁、rootfs 设备节点脚本和产物已另存到 `../ap-hw2/`、`../../out/ap-hw2/`。
>
> 这包当前能可靠复现的是：**（a）用 `out/ice-414/` 归档产物重跑 QEMU 启动（已复测）；（b）这一轮的源码补丁内容、配置和应用顺序。**

## 1. 文件清单

### Buildroot 源树补丁
- `buildroot/buildroot-local-changes.patch`：对 `teslamotors/buildroot`（分支 `buildroot-2019.02`，提交 `eb1f78b`）工作树的 10 个文件改动，包括：
  - `support/download/git`：commit 已在缓存时跳过 fetch；
  - `package/Makefile.in`：host `-fcommon`、`C++ -std=gnu++11`；
  - `ap-google-breakpad` / `minijail` hash 更新；
  - `libnih` / `perl` 的 host 兼容；
  - `fs/common.mk`、`fs/cpio/cpio.mk`：让 fakeroot 下的 makedevs / mknod 跳过（因此归档 rootfs 是 0 个设备节点）；
  - `zip` 改为本地 `file:///home/builder/buildroot/output/dl` 的 3.0 源（**换机器需改路径**）。
- `configs/ice-mrb-4.14.config`：本次使用的 `.config`（由 `ice-mrb_defconfig` 起步，内核改为 `62a96805`，并带有前面 ICE 构建的环境配置）。

### Host 工具兼容（另包）

- `../host-tools/`：之前只在 WSL 构建树里的 host 工具兼容补丁，含 Buildroot package 补丁、`e2fsprogs`/`vsomeip` 的 Buildroot hook，以及 `apply-host-tools.sh`；逐项说明见 `../host-tools/README.md`。**必须在基础 Buildroot patch 之后应用。**

### 按 Buildroot package 目录使用的补丁
**把这些文件复制进对应目录即可被 Buildroot 自动应用**（编号放在现有补丁之后）：

| 文件 | 复制到 |
|---|---|
| `dbus/0001-tesla-capi-dbus.patch` | `package/dbus/` |
| `mesa3d/0005-tesla-gl2ext-remove-GLdouble.patch` | `package/mesa3d/` |
| `qt/0017-tesla-qfiledialog-uic-names.patch` | `package/qt/` |
| `qt/0018-tesla-lrelease-foreach.patch` | `package/qt/` |
| `qt/0019-tesla-pre-generated-ui-headers.patch` | `package/qt/` |

说明：
- **dbus**：`dbus-1.12.10` 的扩展 API。合并了 capicxx 源码自带的 3 个必需补丁（第 4 个 1.12.10 已含），并处理了 1.12.10 中 `_dbus_check_is_valid_signature` 已改名为 `dbus_signature_validate` 的问题。源码来源保留在 `dbus/original-capicxx/`。
- **mesa3d**：删掉 `include/GLES2/gl2ext.h` 里 `GL_NV_path_rendering` 段的 `typedef double GLdouble;`，否则和 Qt4 的 `qgl.h`（GLES2 下 `typedef GLfloat GLdouble;`）冲突。
- **Qt**：
  - `0017`：`src/gui/dialogs/qfiledialog.cpp`，把 175 处 `qFileDialogUi->旧对象名` 换成本环境 `uic` 生成的类名成员名；
  - `0018`：`tools/linguist/shared/translator.cpp`，把只遍历第一项的 `Q_FOREACH` 换成下标循环（否则 `lrelease` 生成 `.qm` 失败）；
  - `0019`：加入 6 个预生成的 Ui 头（`qprintwidget`、`qprintpropertieswidget`、`qprintsettingsoutput`、`qpagesetupwidget`、`qfiledialog`、WebKit `tests/hybridPixmap` 的 `ui_widget`），其中 5 个带旧对象名别名，`qfiledialog` 用类名。
  - 如果某一步里 qmake/构建仍把这些头重新生成，`qt/fallback-ui-headers/install-ui-headers.sh <qt源码树>` 可以再覆盖一次（只需 5 个非 qfiledialog 的头；qfiledialog 的 cpp 补丁依赖当前 uic 的类名输出）。

> uic 备注：本机 Qt 4.8.7 的 `uic` 实测生成的是**类名成员**（QPushButton→pushButton 等），而 Qt 源码里的 cpp 用的是对象名。我们对比过 `driver.cpp / ui4.cpp / uic.cpp / ui4.h / main.cpp` 与上游 Qt 4.8 一致，所以这**更像是旧 Qt 在新宿主工具链下的兼容问题，根因未定**；不要把这条当成特斯拉源码公开不全的证据。

### Linux 4.14 内核（在源码解压后手动打）
这两个补丁不在（也不应放在）`BR2_LINUX_KERNEL_PATCH` 里——该选项也会作用到 linux-headers 包，而 headers 版本不同。

- `kernel-4.14/0001-scripts-Makefile-host-crypto.patch`：`scripts/Makefile` 的 `CRYPTO_LIBS/CFLAGS` 不再走 pkg-config（本构建的 pkg-config 包装指向目标 sysroot），改为 host 的 `-lcrypto`。
- `kernel-4.14/0002-tools-objtool-host-zstd.patch`：objtool 的 host 链接显式用系统 libzstd（本构建 host 的 libzstd 1.3.5 没有 `ZSTD_compressStream2`，系统 1.5.7 有）。

应用时机：内核源码解压后、编译前，在 `output-ice/build/linux-62a.../` 里：

```bash
patch -p1 < /mnt/d/study/ai-jms/tesla-build/patches/ice-414/kernel-4.14/0001-scripts-Makefile-host-crypto.patch
patch -p1 < /mnt/d/study/ai-jms/tesla-build/patches/ice-414/kernel-4.14/0002-tools-objtool-host-zstd.patch
```

（也可以用 `make O=... linux-extract` 先把源码解出来再打。若你宿主的 libzstd 路径不同，改 `0002` 里的地址。）

### 启动内存盘
- `initrd/init`：initramfs 的 `/init`：挂 proc/sys/devtmpfs，`losetup` 挂 `/rootfs.squashfs`，chroot 进 rootfs，跑目标 `busybox` / `libc.so.6 --version` / `openssl version`，然后 poweroff。
- `initrd/make-initrd.sh ROOTFS.squashfs OUTPUT.cpio`：用 static busybox（建议 `apt install busybox-static`）重做 `ice-boot.cpio`。

QEMU 参数记录在 `../../out/ice-414/boot-ice-4.14.sh`。

## 2. 应用顺序（源码级）

1. `git clone -b buildroot-2019.02 https://github.com/teslamotors/buildroot.git`
2. `git -C buildroot apply .../buildroot/buildroot-local-changes.patch`
3. 复制 `configs/ice-mrb-4.14.config` 到 `output-ice/.config`（或从 `make ice-mrb_defconfig` 起步，把 `BR2_LINUX_KERNEL_CUSTOM_REPO_VERSION` 和 `BR2_LINUX_KERNEL_VERSION` 都改成 `62a96805af3ed184d57681e3abf438476f5d6c5f`）。
4. 把第 1 节表格里的包补丁复制到 `package/<pkg>/`。
5. 内核源码出来后打 `kernel-4.14/` 两个补丁。
6. 应用 `../host-tools/apply-host-tools.sh <buildroot>`（先复制 package 补丁，再打 e2fsprogs/vsomeip 的 Buildroot hook；须在基础 Buildroot patch 之后），然后 buildroot 编译。
7. 用 `initrd/make-initrd.sh` 生成内存盘，按 `REPRO.md` 的 QEMU 命令启动。

## 3. 本包的验证

- dbus 合并补丁：已在 clean 的 `dbus-1.12.10` 上 `patch -p1` 通过。
- Qt `0017`、`0018`、内核两个补丁：已在各自 clean 源文件上 `patch -p1 --dry-run` 通过。
- Qt `0019`：已验证可在空目录创建 6 个 `.uic/release-shared/*.h`（GNU patch 会建目录）。
- Buildroot 源树补丁：已在 HEAD 的 10 个文件上 `git apply` 通过。
- 归档 `out/ice-414/` 的 `bzImage` + `ice-boot.cpio`：从 D 盘（`/mnt/d`）用 QEMU 复测通过；用 `initrd/make-initrd.sh` 重新生成的内存盘也启动通过。
- host 工具补丁见 `../host-tools/README.md`：13 个 package 补丁已在 clean 源 + 既有补丁基础上 `patch --dry-run` 通过，应用脚本已在 buildroot HEAD + 本包 Buildroot patch 的临时 worktree 上跑通，vsomeip CRLF 修正已验证；e2fsprogs hook 与完整 clean rebuild 尚未验证。

## 4. 目前仍不包含
- 上游修正；这些都是本地构建补丁。
- AP HW3 rootfs（AP HW2 的内核路径补丁、rootfs 脚本与产物在 `../ap-hw2/` 和 `../../out/ap-hw2/`）。
- 官方 Tesla initramfs（公开仓库缺 `libheci`）；Tesla 的 init/UI 不公开。
- 完整 clean rebuild 的验证（host 工具与 AP HW2 材料均已导出；全量重建未执行）。

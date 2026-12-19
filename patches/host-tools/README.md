# host-tools 兼容补丁包（AP / ICE / 嵌套 initramfs）

日期：2026-12-15

这是之前只在 WSL 构建树里的 host 工具/构建兼容修补的导出。它们和 `patches/ice-414/` 配套使用，目标是让 **AP 与 ICE 两套 buildroot 构建都能从 clean 走到原来的结果**。

> 前提：先应用 `patches/ice-414/buildroot/buildroot-local-changes.patch`（含 `support/download/git`、`package/Makefile.in` 的 `-fcommon`/`-std=gnu++11`、hash、fakeroot/device-node 处理、zip 等 10 个文件改动）。本包在这之上应用。

## 1. 包含什么

### Buildroot package 补丁（复制到 `package/<pkg>/`）

| 文件 | 作用 |
|---|---|
| `package-patches/cmake/9001-tesla-cmake-limits-include.patch` | host cmake 3.8.2：`cmServerProtocol.cxx` 补 `#include <limits>`（GCC 12 下找不到 `std::numeric_limits`） |
| `package-patches/m4/9001-tesla-m4-sigstksz.patch` | m4 1.4.18：`lib/c-stack.c` 关掉 `SIGSTKSZ < 16384` 分支（新 glibc 下 sigstksz 比较报错） |
| `package-patches/fakeroot/9001-tesla-fakeroot-stat-ver.patch` | fakeroot 1.20.2：`libfakeroot.c` 补 `_STAT_VER`（glibc 2.43 已不给该宏） |
| `package-patches/python/9001-tesla-python2-sinpi.patch` | Python 2.7.15：`sinpi` → `py_sinpi`（glibc 的 `sinpi` 符号冲突） |
| `package-patches/python3/9001-tesla-python3-sinpi.patch` | Python 3.6.3：同上 |
| `package-patches/python3/9002-tesla-python3-minimal-uuid.patch` | host-python3 的 `Lib/uuid.py` 换成无 ctypes 的最小实现（本机 host python 的 ctypes 导入会段错误；本配置未启用 target python3） |
| `package-patches/ninja/9001-tesla-ninja-pipes-shlex.patch` | ninja 1.8.2：`import pipes` → `import shlex as pipes`（Python 3.13+ 已移除 pipes） |
| `package-patches/grpc/9001-tesla-grpc-gettid.patch` | grpc 1.16.1：三个文件里本地 `gettid` 改名 `gpr_gettid`（glibc 2.30+ 有 gettid 声明）；host 和 target 共用 |
| `package-patches/meson/9001-tesla-meson-no-ctypes.patch` | meson 0.49.0：去掉 `ctypes` 导入，指针大小直接写 8（同样绕开 host ctypes 段错误） |
| `package-patches/libglib2/9001-tesla-libglib2-warn-format-overflow.patch` | glib 2.56.3：编译警告列表加 `-Wno-error=format-overflow`（原 Makefile 里强制 `-Werror=format=2`） |
| `package-patches/libglib2/9002-tesla-glib-mkenums-hash-escape.patch` | glib 2.56.3：`gobject/glib-mkenums.in` 把 `\#` 还原成 `#`（避免 gstreamer 的 glib-mkenums 生成 `\#include`） |
| `package-patches/glibc/glibc-2.28-94-g4aeff335ca19286ee2382d8eba794ae5fd49281a/9001-tesla-glibc-gnu-makefile-deps.patch` | glibc 2.28（Tesla 分支）：`sysdeps/gnu/Makefile` 去掉 `$(object-suffixes:=.d)` 依赖，避免 make 4.4 卡在 stdio-common |
| `package-patches/google-breakpad/9001-tesla-breakpad-tgkill-max.patch` | breakpad：本地 `tgkill` 改名 `breakpad_tgkill`、`std::max<unsigned>`（GCC 12）；host/target 共用 |

说明：
- 包补丁编号用 `9001/9002`，保证在 Buildroot 原有补丁之后应用；包补丁会按 Buildroot 的规则同时作用于 target 版本和 host 版本（只有相应包被编时才会生效）。
- 所有文件名/编号在 `package-patches/` 里已经是可直接复制的形态。
- 本包不含 Qt（`qfiledialog.cpp`、`lrelease`、预生成 Ui 头）、dbus、Mesa、Linux 4.14 内核这些；它们在 `patches/ice-414/`。

### Buildroot 源树补丁

- `buildroot/0001-tesla-e2fsprogs-vsomeip-build-hooks.patch`
  - `package/e2fsprogs/e2fsprogs.mk`：给 E2FSPROGS（和 HOST_）的 `CONF_ENV` 加 `ac_cv_path_mkdir=/bin/mkdir`，让 `MKDIR_P` 生成绝对路径 `/bin/mkdir -p`，避免 `config/install-sh: No such file`。
  - `package/vsomeip/vsomeip.mk`：加 `VSOMEIP_POST_EXTRACT_HOOKS`，在打补丁前把 `implementation/endpoints/src/local_client_endpoint_impl.cpp` 的 CRLF 去掉，否则 Buildroot 自带的 boost 补丁会 hunk FAILED。

### 应用脚本

```sh
./apply-host-tools.sh /path/to/buildroot
```

它会：
1. 把 `package-patches/.` 复制到 `buildroot/package/`（含 glibc 版本子目录）；
2. 给 Buildroot 源树打 e2fsprogs/vsomeip 的 hooks patch（已经有 `.git` 时用 `git apply`，否则用 `patch`）。

必须在 `patches/ice-414/buildroot/buildroot-local-changes.patch` **之后**执行。

## 2. 验证情况

- 13 个源码补丁都已在「clean 上游源 + Buildroot 已有补丁」之后的目录上 `patch --dry-run` 通过（base 用各自的 dl 归档）；不是只对当前构建树打。
- `apply-host-tools.sh` 已在 `buildroot` HEAD + `buildroot-local-changes.patch` 的临时 git worktree 上跑通：hooks 正常应用、包补丁被复制到正确目录。
- vsomeip 的 CRLF 去除 + 两个 Buildroot 自带补丁应用已在 clean 源上验证通过。
- e2fsprogs 的修法依据其 `configure` 的 `ac_cv_path_mkdir` 分支（`MKDIR_P="$ac_cv_path_mkdir -p"`）。**未重新跑一遍完整 target e2fsprogs 构建**。
- **没有做完整的 clean buildroot 重建**（全量需要数小时）；本轮验证是补丁级 + 局部行为级。

## 3. 还不够的地方

- **AP HW2 的非 host 部分**已另存到 `../ap-hw2/`：3.18 内核私有同级仓库路径补丁、AP 配置、rootfs 设备节点/属主后处理脚本；AP 产物在 `../../records/ap-hw2/`。
- **AP HW3 rootfs** 仍未构建。
- **完整 clean rebuild**仍未做（全量数小时）。
- **AP 嵌套 initramfs**（`linux-initramfs-1`）使用同一个 Buildroot package 目录，理论上有包补丁就会生效；没有单独 clean 验证。
- AP 的 `ap-google-breakpad` 当时没有打 breakpad 补丁（AP 侧没触发），所以这里也没有给该包加；如从 clean 重编 AP 时它复现错误，再把 breakpad 补丁复制一份过去。
- 嵌套 initramfs 的 `host-gcc 5.5` C++17 问题：由基础 `package/Makefile.in` 的 `-std=gnu++11` 和 `-fcommon` 解决，不是单独补丁。

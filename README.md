# tesla-open-study

特斯拉公开车端源码的构建、补丁与复现记录。

这是一个独立研究仓库，不是特斯拉官方项目，也不包含特斯拉的专有应用、Toolbox 或实车数据。

## 做了什么

用 2026 年 12 月 15–16 日的实际构建，核对特斯拉公开仓库能走到哪一步：

| 目标 | 实测结果 | 复现材料 |
|---|---|---|
| AP HW3 内核 | `Image` 19,173,888 B，318 个 `.ko`；未启动 | `records/hw3-verify-20261216/` |
| AP HW2 内核 + rootfs | 编出整套产物；未做内核启动 | `records/ap-hw2/` |
| ICE（Intel 座舱） | 编出内核与 rootfs，并在 QEMU 里跑到 glibc 用户态 | `records/ice-414/`、`docs/REPRO.md` |
| AMD / Info-Ryzen | 未编译 | 配置线索见 `records/audit-20261216/` |
| coreboot | 未编译 | — |

“AP HW3 只到内核”“ICE 跑到用户态”分别表示什么，见 `docs/REPRO.md` 和 `docs/FINDINGS.md`。它们都不是一整套可上车的特斯拉系统。

## 仓库结构

```text
docs/       构建结果与技术发现、ICE 复现步骤
patches/    AP HW2、ICE、host-tools 的补丁、配置和修复脚本
records/    构建日志、启动日志、配置、校验和与产物清单
evidence/   原始运行日志
```

几个入口：

- `docs/FINDINGS.md`：三轮构建的结果、环境与主要问题
- `docs/REPRO.md`：ICE x86 构建与 QEMU 启动的复现步骤
- `patches/ap-hw2/README.md`：AP HW2 的补丁顺序与 rootfs 修复
- `patches/*/README.md`：各组补丁的用途

按目标找过程：

- AP HW3 → `docs/FINDINGS.md` + `records/hw3-verify-20261216/build.log`
- AP HW2 → `patches/ap-hw2/README.md` + `records/ap-hw2/`
- ICE → `docs/REPRO.md` + `patches/ice-414/` + `records/ice-414/`
- AMD / coreboot → 未编译，仅见 `records/audit-20261216/` 与分支说明

## 上游与版本

仓库里的补丁和脚本针对以下特斯拉公开仓库；上游源码本身不在此仓库：

- `teslamotors/linux`：`tesla-4.14-hw3`（`31b65cbdc`）、`intel-4.14`、`tesla-3.18-hw2` 等
- `teslamotors/buildroot`：`buildroot-2019.02`、`buildroot-2021.02`、`buildroot-ap`
- `teslamotors/coreboot`：`tesla-4.6-hw3`、`tesla-4.12-amd`
- `teslamotors/vehicle-command`、`teslamotors/liblithium`（仅主机侧构建）

具体 commit、工具链和产物校验值见 `docs/FINDINGS.md`、`docs/REPRO.md` 与各 `SHA256SUMS`。

## 没有入库的东西

- 上游源码压缩包（约 152 MB）及解压后的源码树；
- 完整构建目录（约 278 MB）和内核、rootfs、initrd 等二进制产物；
- 特斯拉专有二进制、Toolbox、实车数据。

这样处理是为了让仓库保持可浏览、可复制。大产物的大小和 SHA-256 记录在对应 `records/*/SHA256SUMS` 与 `docs/FINDINGS.md` 中；ICE 按 `docs/REPRO.md` 复现，AP HW2 看 `patches/ap-hw2/README.md`，AP HW3 看 `docs/FINDINGS.md`。

## 许可

本仓库原创的文档、脚本与补丁说明采用根目录 `LICENSE` 中的 MIT 许可。特斯拉及第三方上游代码仍受各自许可证约束，详见 `NOTICE.md`。

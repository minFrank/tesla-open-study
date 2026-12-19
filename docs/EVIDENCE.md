# ep02 v5 · 来源与核对记录（2026-12-19 更新）

- 用途：给 `draft-v5.md` / `ep02-v5.html` 做事实核对；不发布。
- 原则：官方仓库/官方文档优先；公开资料的代际编号单列；自测结果与官方材料分开；未测就写未测。


> 2026-12-17 决定：不再为 `mcu-infoz` 购买 Tesla Toolbox 或找实车做官方逐字核对；正文和图继续保留 `*`。同日二次编辑时把正文的 `mcu-infoz` 细节移到图 2 图注与本记录，并修正应用层逻辑、缩写与重复段；另按终审建议新增图 3“车端公开源码：2018 vs 现在”。2026-12-18 再将正文插图与封面统一改为轻科技动漫风（无角色、无官方 logo）。同日按用户要求把“两条计算线 + 四层运行链”严格限定为本文核对框架，不再表述为特斯拉官方体系；随后一度选定 2022 Model 3 为目标配置，最后按用户要求放弃车型样本，正文改为按硬件代际和公开仓库核对；Model 3 维修手册只保留为 Car Computer 总成结构的官方例子。2026-12-19 主文改为四节，原附录（仓库矩阵、2018 边界、实测明细）整体移入本记录第 7 节。完整分支核对仍在图注、本文和本记录。

## 1. 特斯拉官方入口与文档

### 官方仓库

- https://github.com/teslamotors
- https://github.com/teslamotors/linux
- https://github.com/teslamotors/buildroot
- https://github.com/teslamotors/coreboot
- https://github.com/teslamotors/vehicle-command
- https://github.com/teslamotors/liblithium

### 原官方开源页（本轮未作为有效来源使用）

- `https://www.tesla.com/opensource`
  - 直连本次返回 403；第三方阅读器读取目标页返回 404；带尾斜杠返回 403。
  - 官方 Model 3 车主手册仍引用该地址，但本稿没有把它当作可访问来源。
- 官方文档仍能确认“使用开源软件”的说法：
  - Model 3 Owner's Manual：“Tesla uses software created by the Open Source community. Please visit Tesla’s Open Source software website at www.tesla.com/opensource.”
  - https://www.tesla.com/ownersmanual/model3/en_lt/GUID-AD66E57E-0BA2-4567-BD90-7267A34CB7BB.html

### 官方硬件口径（服务公告 / 手册）

> 这些页面直连会返回 403；本轮通过第三方文本阅读器读到正文，实际页面链接仍保留给用户浏览器核对。

- Tesla Service Bulletin **SB-22-00-007**：
  - https://service.tesla.com/docs/ServiceBulletins/External/SB/SB-22-00-007_Update_Firmware_to_Allow_Navigate_on_Autopilot_to_Comply_with_European_Regulations_R1.pdf
  - 正文：Autopilot Computer 字段 `2.0 Computer` = HW2.0；`2.5 Computer` = HW2.5；`Full self-driving computer` = HW3.0；Infotainment Processor 字段 `NVIDIA Tegra` = Tegra based MCU。
- 2021+ Model X Service Manual，标题《车载电脑 (HW4)（拆卸和安装）》：
  - https://service.tesla.com/docs/ModelX/ServiceManual/Palladium/zh-cn/GUID-96F8CF28-98CF-47C4-9D06-E3EC78EB799D.html
- 2015–2020 Model X Service Manual，含 `Disposal Procedure (NVIDIA Tegra MCU)` 与 `Disposal Procedure (Intel Atom MCU)`：
  - https://service.tesla.com/docs/ModelX/ServiceManual/en-au/air/GUID-5317CA68-2262-4E88-B560-AA9C1F07027D.html
- Model 3 Service Manual，标题《Car Computer (Info-Ryzen)》：
  - https://service.tesla.com/docs/Model3/ServiceManual/en-au/air/GUID-73AAAF4A-5555-4FA0-8B95-E4D652112721.html
- Tesla Service Mode Release Notes，正文出现 “AMD Ryzen™ infotainment processor”：
  - https://service.tesla.com/docs/Public/ServiceMode/release-notes.html

**结论：** HW2.0/HW2.5/HW3.0、HW4 和（信息娱乐用）Tegra / Intel Atom / AMD Ryzen 硬件类别有官方来源；`MCU1/MCU2/MCU3` 这些编号本身仍是公开资料常用叫法，不等于官方逐项命名。软件分支与硬件代际的对应仍按推断标注。

## 2. 官方仓库分支（2026-12-16 核对）

### linux：8 个 heads

- `amd-5.4`
- `intel-4.1`
- `intel-4.14`
- `tegra-2.6`
- `tegra-4.4`
- `tesla-3.18-hw2`
- `tesla-3.18-hw25`
- `tesla-4.14-hw3`

核对命令：`git ls-remote --heads https://github.com/teslamotors/linux.git`

### buildroot：3 个 heads，配置范围已逐分支核对

- `buildroot-ap` = `fb9fa1f65c0ffb50695d620d74249b3ca10f7583`
  - 相关配置：`ap-hw2`、`ap-hw25`、`ap-hw2i`
- `buildroot-2019.02` = `eb1f78b88f9ed63f1ea0cb35ddd788bb0a302e62`
  - 相关配置：`ap-hw2`、`ap-hw2_model3`、`ap-hw2i`、`ap-hw25b`、`ap-hw3`、`ap-hw3_model3`、`ap-hw3i`、`ap-hw3r`、`ice-elk`、`ice-elk_modelsx_info2`、`ice-mrb`、`ice-mrb_modelsx_info2`、`ice-mrbi`、`mcu-cid`
- `buildroot-2021.02` = `2a0ecbcaeacacd3b3eaed0485bc32ecc610c9c86`
  - 与 2019.02 同类配置；另含 `mcu-infoz`、`mcu-infozr`
  - `mcu-infoz` / `mcu-infozr` 引用 linux `amd-5.4` 的 `infoz` / `infozr` 配置，使用 Linux 5.4；`mcu-infoz` 还启用了 `BR2_PACKAGE_LIBDRM_AMDGPU` 等 AMD 显示相关项。

> 这说明此前“MCU3 没有 Buildroot 配置”的说法需要修正：至少 2021.02 有 `mcu-infoz` / `mcu-infozr` 两个 AMD 内核配置。它们是否就是 MCU3 的构建配置，仍需核实，本文按“待核”处理。
>
> 配置列表原始文件：`D:\study\ai-jms\tesla-build\out\audit-20261216\configs-buildroot-*.txt`

### coreboot：2 个 heads

- `tesla-4.6-hw3`
- `tesla-4.12-amd`

已克隆 `tesla-4.6-hw3`（`ea19341`，2019.40.50）检查路径；顶层没有带 `tesla` / `hw3` 字样的 mainboard 目录或直接对应的 board defconfig，未做 board 级编译，因此仍记为“未编译”。

### 其他

- `vehicle-command`：`main` 存在；本轮 checkout `c5bdbc3`。
- `liblithium`：`main` 存在；本轮 checkout `7ab14d2`。

## 3. 特斯拉 2018 年邮件（官方公司邮件，经媒体引述）

- Electrek 2018-05-19：https://electrek.co/2018/05/19/tesla-releases-softwar-open-source-licences/
- 邮件原句：
  > “It does not contain the proprietary applications Tesla has built on top of this system image such as the actual Autopilot software stack, Nvidia proprietary binaries, etc.”
- 上下文：邮件说列出的仓库包含 Autopilot 平台系统镜像的 Buildroot 材料，以及对应板子和 Model S/X 上 NVIDIA Tegra 车机的内核源码。
- 限制：我仍未找到特斯拉官网对这份邮件的独立存档；引用以 Electrek 引述为准。
- SFC 2018 评审（独立）：
  - https://lists.sfconservancy.org/pipermail/ccs-review/2018-May.txt

## 4. 自测与复验结果

### HW3 内核复验（2026-12-16）

- 分支：`tesla-4.14-hw3`，HEAD `31b65cbdc`
- 配置：`make ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- defconfig`
- 编译：`make -j$(nproc) ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- HOSTCFLAGS="-fcommon" KCFLAGS="-Wno-error" Image modules`
- 编译器：Ubuntu aarch64-linux-gnu-gcc 15.2.0
- 结果：
  - `arch/arm64/boot/Image` = **19,173,888 B**（18.29 MiB）✅
  - `vmlinux` = **220,277,568 B**（210.07 MiB）
  - `.ko` 模块：**318 个** ✅
  - Image SHA-256：`2170da6e5a28fc506497b0cc30f40634526a70ca565f90225d11cd429255204f`
- 产物与日志已复制到：
  - `D:\study\ai-jms\tesla-build\out\hw3-verify-20261216\Image`
  - `...\kernel.config`
  - `...\build.log`
  - `...\modules-files.txt`
  - `...\System.map`
- 未在 QEMU 或实车启动；照旧只到内核编译和模块构建。

### 其他已核对产物

| 项目 | 路径/记录 | 核对 |
|---|---|---|
| AP HW2 内核 Image | `...\out\ap-hw2\Image` = **17,627,640 B** | 存在 |
| AP HW2 rootfs | `...\out\ap-hw2\rootfs.squashfs` = **27,656,192 B** | 存在 |
| AP HW2 initramfs | `...\out\ap-hw2\initramfs.cpio.xz` = **1,855,624 B** | 存在 |
| AP HW2 dtb | 3 个 | 产物目录 |
| AP HW2 用户态 | `evidence/hw2-user-run.log` | qemu-user 下跑 busybox / openssl；未启动内核 |
| ICE bzImage | `...\out\ice-414\bzImage` = **4,816,848 B** | 存在 |
| ICE rootfs | `...\out\ice-414\rootfs.squashfs` = **105,914,368 B** | 存在 |
| ICE 启动日志 | `evidence/ice-414-boot.log`、`ice-boot.log` | glibc 用户态启动记录；自制 initramfs |
| HW2 内核补丁 | `...\patches\ap-hw2\kernel-3.18\0001-tegra-in-tree-paths.patch` | `--- a/` 文件头 11 个 |

### 主机侧构建验证（新增，外部项目）

- `vehicle-command`（commit `c5bdbc3`）：
  - `go version`：go1.26.8 linux/amd64
  - `go build ./...` 退出码 0
  - `go build -o .../vehicle-command-tesla-control ./cmd/tesla-control` 成功
  - `tesla-control --help` 正常打印用法（帮助文本存 `...\out\hw3-verify-20261216\vehicle-command-help.txt`）
  - 未连接实车，不构成车端运行验证。
- `liblithium`（commit `7ab14d2`）：
  - Cargo 1.93.1 / rustc 1.93.1；`cargo build --release` 退出码 0
  - 生成 `target/release/lith-sign`、`lith-verify`、`lith-keygen`、`gimli-hash`
  - `lith-verify --help` 打印 usage；未做完整签名校验测试。
  - `target/release/lith-keygen --help` 未输出（该二进制不按 help 输出），这不影响构建结论。
- `coreboot`：如上，未做 board 级编译。

## 5. 不确定 / 待核

1. **MCU1–MCU3 编号**：官方服务文档按硬件类别称 `NVIDIA Tegra MCU`、`Intel Atom MCU`、`Ryzen`；`MCU1/2/3` 是公开资料常用编号。它们与软件分支的对应仍是推断。
2. **`mcu-infoz` / `mcu-infozr` → MCU3**：2021.02 的配置使用 AMD 5.4 内核，`mcu-infoz` 还启用 AMDGPU；这很像 MCU-Z/MCU3，但没有找到可直接引用的官方“mcu-infoz = MCU3”说明，仍标待核。

   **核对路径（按证据强度）**
   - 代码层：`buildroot-2021.02` 的 `configs/mcu-infoz_defconfig` 指定 `BR2_LINUX_KERNEL_DEFCONFIG="infoz"`；`linux/amd-5.4/arch/x86/configs/infoz_defconfig` 的关键项是 `CONFIG_X86_AMD_PLATFORM_DEVICE=y`、`# CONFIG_CPU_SUP_INTEL is not set`，且 `mcu-infoz_defconfig` 启用 `BR2_PACKAGE_LIBDRM_AMDGPU`。这能证明它是 AMD 平台，不能仅凭此证明它就是 MCU3。
   - 官方硬件口径：Tesla Service Mode Release Notes / Model 3 Service Manual 将 AMD Ryzen 称为 `Infotainment Processor` / `Car Computer (Info-Ryzen)`；这与 MCU-Z/MCU3（AMD Ryzen）一致，但没有直接写 `infoz`。
   - 字符串层：TeslaMotorsClub 用户报告的 Tesla Garage `car computer` 属性中，`infoz` 对应 AMD CPU、`ice` 对应 Intel CPU（论坛证据，非特斯拉官方文档）：
     https://teslamotorsclub.com/tmc/threads/some-2022-model-ys-shipping-with-mcu3-amd-ryzen.251958/page-43#post-6423895
   - 更直接的核对：在带 AMD Ryzen 的 2021+ Model S/X（或后续 AMD Model 3/Y）上，Service Mode → Additional Vehicle Information 查看 `Infotainment Processor`；再用 Toolbox/Garage 读取 `car computer` 属性，若为 `infoz`，才能把字符串与 MCU3 直接对应。
   - 反向注意：TCU 安全研究里也出现 Linux `infoz` 内核（TCU 不是 MCU），所以内核名字本身不足以定论，必须结合 `mcu-` 前缀、AMD 显示配置和车辆服务属性（Security Analysis of LTE Connectivity in Connected Cars: A Case Study of Tesla，https://arxiv.org/abs/2510.22024）。
   - 结论：目前是“多条公开证据交叉支持的高置信推断”，不是官方逐字对应；文章保留 `*`。
3. **coreboot `tesla-4.12-amd` → MCU3**：分支名为 `amd`；与 MCU3 的对应属推断。
4. **`—`**：仅表示在本次核对的公开分支/配置中未找到，不代表不存在。
5. **coreboot 启动链**：只核对到公开的 coreboot 源码；完整启动链、安全启动组件和专有二进制不在本次核对范围。
6. **AP HW1、ICE**：HW1 和 ICE 的编号/名称来自公开资料；ICE 与 Intel 分支的对应依赖公开代码和公开资料。
7. 其他特斯拉 GitHub 项目（工具类、非车端类）未逐一纳入；特斯拉的 2026 年 Model S/X 开源计划报道也未当作已发布源码纳入；正文不锁车型；Model 3 维修手册仅作 Car Computer 结构示例；AP/FSD 与座舱按两个部分核对。
8. 2018 年邮件没有找到特斯拉官网独立存档；仍以 Electrek 引述为准。

## 6. 未做 / 禁止事项

- 已将 v5 更新到公众号草稿箱（2026-12-19，同一 media_id）；正文四节，原附录移至本记录第 7 节；**未发表、未群发**。
- 没有改动 content-ops 文章状态。
- 没有编译/运行 coreboot；没有把 `vehicle-command`/`liblithium` 的主机侧构建说成车端运行。
- 没有把“2026 年 Model S/X 计划开源”的报道当作已发布源码。

## 7. 从公众号正文移出的附录

### 仓库覆盖对照

![不同代际的仓库覆盖矩阵（参考）](./shots/ep02-v6-matrix.png)

### 2018 年的公开边界

2018 年，软件自由保育协会（Software Freedom Conservancy，SFC）检查了特斯拉公开的 Linux 和 Buildroot 两个仓库。特斯拉在给社区的邮件里划了公开边界：

> “It does not contain the proprietary applications Tesla has built on top of this system image such as the actual Autopilot software stack, Nvidia proprietary binaries, etc.”

也就是说，公开仓库里没有 Autopilot、FSD、车机界面这些专有应用，也没有 NVIDIA 的专有组件。

2018 年和 2026 年对照：

![公开仓库范围：2018 vs 现在（不同代际参考）](./shots/ep02-v6-scope.png)

### 实测明细

下表是具体构建和运行记录；QEMU 是模拟器，“用户态”指系统已经启动到可以运行程序。

| 仓库 | 在车端的位置 | 不同代际的实测记录 |
|---|---|---|
| `teslamotors/linux` | 内核 | 编过 HW3、HW2 和 ICE（Intel）内核；ICE 内核在 QEMU 启动过；AP 未做启动验证 |
| `teslamotors/buildroot` | 用户态 / 根文件系统 | 编出 HW2 整套根文件系统和 ICE 根文件系统；ICE 用自制启动内存盘跑到用户态；HW2 根文件系统只在模拟器的用户态模式跑过 |
| `teslamotors/coreboot` | 启动固件 | 未编译，未运行 |
| `teslamotors/vehicle-command` | 车控开发包（外部） | 在开发机上构建通过；命令行帮助可启动；未连接实车 |
| `teslamotors/liblithium` | 密码库（外部） | 在开发机上构建通过；命令行帮助可启动；未做签名验证 |

另外，公开源码树也不是直接可编：HW2 内核缺一个树外的 GPU 组件，我改了 11 个文件；ICE 缺一个通信库，启动内存盘只能自己做。SFC 2018 年也指出安装说明不完整。

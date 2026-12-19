> 2026-12-15：ICE x86（buildroot 2019.02 + Linux 4.14）的补丁与启动材料见本目录 `REPRO.md`、`patches/ice-414/`、`patches/host-tools/`、`out/ice-414/`；AP HW2 的补丁/配置/rootfs 脚本与产物见 `patches/ap-hw2/`、`out/ap-hw2/`。下方 2026-11-09 的 AP HW3 计划保留。

# 第 2 期 · 编译特斯拉源码：目录规划与执行方案

创建时间：2026-11-09
目标：在本机真实编译特斯拉公开的 `tesla-4.14-hw3` 内核，产出可复现的记录与产物，作为系列第 2 期《我试着编译了特斯拉的源码》的素材。

---

## 一、目录结构

```
D:\study\ai-jms\tesla-build\
├── src\                     源码（下载包与解压后的树）
│   ├── linux-tesla-4.14-hw3.tar.gz     GitHub tarball（151.8 MB）
│   └── linux-tesla-4.14-hw3\           解压后的内核树
├── out\                     编译产物与工作目录（out-of-tree build）
│   └── build-<时间戳>\
├── logs\                    每次编译的完整日志
├── notes\                   实验记录（耗时、失败点、结论）
└── README.md                本文件
```

**为什么源码与产物分开**：内核支持 `make O=` 输出到独立目录，源码树保持干净，便于重复编译和对比，也避免污染后无法回退。

---

## 二、执行步骤

### 阶段 1：环境（需管理员）

```powershell
wsl --install -d Ubuntu-24.04
```

重启后在 Ubuntu 内：

```bash
sudo apt update && sudo apt install -y build-essential gcc-aarch64-linux-gnu \
  bison flex libssl-dev bc libelf-dev
```

记录：`uname -r`、`gcc --version`、`aarch64-linux-gnu-gcc --version`。

### 阶段 2：取源码

**源码包已提前下好**（151.8 MB，sha256 = `7cab12e88555b4294c685c660983b665c522c8ed7659b47fdaeff69fd0ea32cf`），放在：

```
D:\study\ai-jms\tesla-build\src\linux-tesla-4.14-hw3.tar.gz
```

**重要：解压到 WSL 自己的文件系统里，不要放在 /mnt/d 上编译。**

原因有两个：

1. **速度**：`/mnt/d` 走的是 Windows 文件系统桥接，编译几十万个文件的 I/O 会慢一个数量级。
2. **权限**：内核构建需要执行 `scripts/` 下的脚本，`/mnt` 挂载的文件权限位不可靠。

推荐做法：

```bash
mkdir -p ~/tesla-build/{src,out,logs}
cp /mnt/d/study/ai-jms/tesla-build/src/linux-tesla-4.14-hw3.tar.gz ~/tesla-build/src/
cd ~/tesla-build/src && tar xzf linux-tesla-4.14-hw3.tar.gz
```

编译产物出来后，再复制回 `D:\study\ai-jms\tesla-build\out\` 归档。

校验下载完整性：

```bash
sha256sum ~/tesla-build/src/linux-tesla-4.14-hw3.tar.gz
# 应为 7cab12e88555b4294c685c660983b665c522c8ed7659b47fdaeff69fd0ea32cf
```

验证关键路径存在：

- `arch/arm64/boot/dts/turbo/turbo-trav-board-rev-b0.dts`
- `arch/arm64/configs/board-rev0_defconfig`
- `arch/arm64/configs/defconfig`

### 阶段 3：配置

```bash
cd /mnt/d/study/ai-jms/tesla-build/src/linux-tesla-4.14-hw3
make ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- O=/mnt/d/study/ai-jms/tesla-build/out/build-1 \
     board-rev0_defconfig
```

用特斯拉自己的配置，而不是通用 `defconfig`——这样编出来的是他们板卡的那套配置。

### 阶段 4：编译

```bash
make ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- O=../out/build-1 \
     -j$(nproc) Image dtbs 2>&1 | tee /mnt/d/study/ai-jms/tesla-build/logs/build-1.log
```

产物：

- `out/build-1/arch/arm64/boot/Image`
- `out/build-1/arch/arm64/boot/dts/turbo/*.dtb`

### 阶段 5：记录

| 记录项 | 取法 |
| --- | --- |
| 编译耗时 | `time make ...` 输出 |
| 产物大小 | `ls -lh Image`、`ls -lh *.dtb` |
| 警告数 | `grep -c warning build-1.log` |
| 错误（若有） | `grep -n "error" build-1.log` |
| 环境版本 | 阶段 1 记录 |

---

## 三、预期与已知风险

**预期**：4.14 是 2017 年的内核，用较新的 GCC 编会出一批警告，但通常能过。arm64 交叉编译在 16 核机器上约 15–25 分钟。

**风险与对策**：

| 风险 | 对策 |
| --- | --- |
| 新 GCC 报 `-Werror` 类错误 | 关掉：`make ... KCFLAGS="-Wno-error"` |
| 缺 `board-rev0_defconfig` 依赖的选项 | 换 `defconfig` 再试，两套结果都记 |
| DTB 引用不存在的 dtsi | 单独编 `make dtbs` 看具体缺哪个文件 |
| 磁盘不足 | D 盘 404 GB，不会触发 |
| WSL 内存占用过高 | 写 `.wslconfig` 限制，如 12 GB |

---

## 四、这一期要回答的问题

1. 特斯拉公开的内核，**拿到手能不能直接编**？
2. 编出来的 `Image` 和 `.dtb`，分别对应什么？
3. 为什么编出来的东西**不是任何一款车的完整系统**？（提示：产品配置在 buildroot 仓库，内核仓库只有 `board-rev0_defconfig`）
4. 从「能编译」到「能上车」，中间还差什么？

---

## 五、素材归档

- 完整编译日志 → `logs/`
- 产物清单与大小 → `notes/results.md`
- 截图（编译过程、产物）→ `notes/shots/`
- 所有数字要能对上日志，供文章的事实可溯检查使用

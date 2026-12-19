# AP HW2（ap-hw2）产物

日期：2026-12-15

这条线是 Tesla **AP HW2** 的 aarch64 buildroot 产物；不是 HW3 的 standalone 4.14 内核，也不是 ICE x86。

## 文件

| 文件 | 大小 | 说明 |
|---|---:|---|
| `Image` | 17,627,640 B | 3.18.123 内核镜像（commit `ea93e1a...`，defconfig `ap-hw2`） |
| `rootfs.squashfs` | 27,656,192 B | 已补设备节点/属主的 rootfs（`/dev/console`、`/dev/null` 存在，属 root） |
| `initramfs.cpio.xz` | 1,855,624 B | buildroot 的 initramfs |
| `tegra186-tesla-das-hw20-rev-c.dtb` | 109,493 B | 设备树 |
| `tegra186-tesla-das-hw25a.dtb` | 110,249 B | 设备树 |
| `tegra186-tesla-das-hw25b.dtb` | 109,409 B | 设备树 |
| `build.log` | 697,534 B | 最终 AP buildroot 构建日志（9,640 行，`Error`/`No rule` 计数 0） |
| `hw2-user-run.log` | 352 B | `qemu-aarch64-static` 跑 HW2 rootfs 的日志（不是内核启动） |
| `hw2-user-archive-run.log` | 419 B | 从归档 `rootfs.squashfs` 复跑 qemu-user 的日志（不是内核启动） |

主要产物 SHA-256：

- `Image`：`4ff922c56bfebca84f440214dac9b31624bbfcab3abfe9acfe9304e40b9fcc0a`
- `rootfs.squashfs`：`dba361c8023c72242d28932f3d77e5b75b04bb9a654f7f38425e4eb30bab769c`
- `initramfs.cpio.xz`：`9815b25d65b28a909ca68fdae8b2f764a2cb46ec12a0a084ab29fc38c7d9da96`
- `tegra186-tesla-das-hw20-rev-c.dtb`：`774274ce82a2530365bd17f6abd0f8f3f83f1ff93ff2ede9cde1a6b6cffd5830`
- `tegra186-tesla-das-hw25a.dtb`：`d835bcf603dba446d944e87c59e8c9f812e7620f32712662d54f4cbd2c61feed`
- `tegra186-tesla-das-hw25b.dtb`：`cf86e0c7b102bd01185e1b37572aa61c3ee55251e380fa6057afe67c3e622885`

`SHA256SUMS` 覆盖全部文件。

## 由来/边界

- 来源构建树：`/home/builder/buildroot/output`；源码与补丁见 `patches/ap-hw2/`。
- **rootfs 的 2 个设备节点和 root/www-data 属主是事后用 root 重跑 `rebuild-rootfs.sh` 补的**。再次 `make` 会退回无设备节点状态；复现时要按脚本再跑。
- AP 的 `qemu-aarch64-static` 用户态运行见 `hw2-user-run.log`；**不是**内核启动。
- 归档的 `rootfs.squashfs` 也已直接用 `qemu-aarch64` 复跑，见 `hw2-user-archive-run.log`：`busybox 1.29.3`、`openssl 1.1.1a` 可运行。
- QEMU arm64 无 Tegra186 机器模型，**没有做 AP 内核启动验证**；需要真机或专用模拟器。
- `build.log` 是最终构建日志；rootfs 的重做是在其之后做的（因此 rootfs 的 mtime 比 build.log/Image 晚）。
- HW3 的 rootfs 尚未编；HW3 standalone 4.14 内核另有产物，不在此目录。

## 使用

详情与源码补丁见 `patches/ap-hw2/README.md`。

---
name: 电鸿认证linux-kernel加签
description: 为 hispark_hi3519dv500 板卡制作电鸿认证 linux-kernel 加签镜像（uImage-fdt）。当用户提到"kernel 加签"、"制作加签镜像"、"电鸿认证 kernel"、"uImage-fdt"、"hispark_hi3519dv500 kernel 签名"等场景时，请主动使用此 skill，即使用户没有明确说出"加签"这个词。
---

# 电鸿认证 Linux Kernel 加签

本 skill 用于为 hispark_hi3519dv500 板卡构建带电鸿 rootfs 验证（加签）功能的 kernel 镜像。

加签的作用是在 kernel 启动时调用 `check_file()` 函数对 rootfs 进行完整性验证（基于 RSA/SM2），防止镜像被篡改。

---

## 前置条件

在执行加签之前，需确保以下条件已满足：

1. **完整编译工程**：工程根目录执行 `hb build` 成功后，才会生成加签所需的 `out/` 目录和 `OBJ/` 编译产物。参考 `README.md` 完成编译设置：
   ```bash
   hb set   # 选择 small -> ipcamera_hispark_hi3519dv500_linux
   hb build
   ```

2. **交叉编译工具链就位**：编译脚本使用 `aarch64-v01c01-linux-musl-` 工具链。该工具链通过 `./build/prebuilts_download.sh` 安装，已完成 `hb build` 的工程通常已经具备。

3. **确认 kernel 目录存在**：
   ```
   out/hispark_hi3519dv500/ipcamera_hispark_hi3519dv500_linux/kernel/linux-5.10/
   ```
   此目录为加签脚本的输入路径（以下简称 `<kernel_dir>`）。

---

## 执行步骤

### 1. 执行加签脚本

从任意目录执行 skill `assets/` 目录下的 `kernel_tb_make.sh` 脚本，传入 `<kernel_dir>` 的绝对或相对路径：

```bash
<skill目录>/assets/kernel_tb_make.sh \
  out/hispark_hi3519dv500/ipcamera_hispark_hi3519dv500_linux/kernel/linux-5.10
```

> 脚本使用 `realpath` 解析路径，因此从工程根目录执行时可以直接使用相对路径。

### 2. 等待编译完成

脚本会依次完成以下操作：
- 将 `base64.o`、`verify_rootfs.a`（rootfs 验证组件）复制到 kernel `init/` 目录
- 将 `kernel_hi3519dv500.patch` 应用到 kernel `init/`（注入 `check_file()` 调用和相关头文件）
- 从 OBJ 目录拷贝 `.config`，并启用 `CONFIG_CRYPTO_RSA=y`、`CONFIG_CRYPTO_SM2=y`，禁用 `CONFIG_DRIVERS_HDF`
- 执行 `make ARCH=arm64 CROSS_COMPILE="aarch64-v01c01-linux-musl-" -j4 uImage`

### 3. 确认产物

脚本执行成功后，加签 kernel 镜像生成在：

```
out/hispark_hi3519dv500/ipcamera_hispark_hi3519dv500_linux/kernel/linux-5.10/arch/arm64/boot/uImage-fdt
```

将此 `uImage-fdt` 烧录到设备即可启用 rootfs 完整性验证。

---

## assets/ 目录说明

| 文件 | 说明 |
|------|------|
| `kernel_tb_make.sh` | 加签构建脚本，本 skill 的核心入口 |
| `kernel_hi3519dv500.patch` | patch 文件，向 `init/main.c` 注入 `check_file()` 调用，并更新 `init/Makefile` 链接验证组件 |
| `verify_rootfs.a` | rootfs 签名验证静态库（预编译） |
| `base64.o` | base64 编解码目标文件，被 `verify_rootfs.a` 依赖 |
| `.config` | 参考 kernel 配置（脚本从 OBJ 目录拷贝实际配置，此文件仅供参考） |

---

## 常见问题

**Q: 脚本报错 `No such file or directory: OBJ/linux-5.10/.config`**  
A: 说明 `hb build` 尚未成功执行，或 OBJ 目录不存在。请先完整编译工程。

**Q: `patch` 命令报 `Reversed (or previously applied) patch detected`**  
A: patch 已经被应用过了。可以跳过此报错，或重新 checkout kernel 源码后重试。

**Q: make 报工具链找不到**  
A: 确认编译环境中 `aarch64-v01c01-linux-musl-gcc` 在 PATH 里。不同同事的环境不同（Docker 容器、自定义路径等），请根据自己的实际环境配置工具链，**不要直接运行 `./build/prebuilts_download.sh`**，以免覆盖已有工具链或污染本地编译环境。

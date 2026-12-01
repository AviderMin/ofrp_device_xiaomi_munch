# OrangeFox Recovery 16.0 设备树（Xiaomi Redmi K40S / munch）
面向接手者的项目说明，当前分支为 **fox_16.0_wifi**。本文按当前工作树的实际文件编写，重点解释「现在是什么」「为什么这样设计」「怎么构建、验证和排障」。文中的设备和构建结论均注明依据；没有实测依据的地方会写明「以实际构建/设备为准」。

## 1. 项目简介
本仓库是小米 **Redmi K40S**（代号 **munch**，型号 **22021211RC**；同平台机型 **POCO F4**）的 **OrangeFox Recovery 16.0 设备树**。设备采用 Qualcomm **SM8250 / kona** 平台，recovery 放在 **boot 分区**（recovery-as-boot），分区方案为 **A/B + 动态分区**。

`fox_16.0_wifi` 分支以设备树 `fox_16.0` 为基础，通过局部清单 `fox_16.0_wifi.xml` 把 `bootable/Recovery` 扩展到 OrangeFox 上游 **`fox_16.0_wifidev`** 分支，从而使用带 WLAN 页面的 Recovery。WLAN 相关适配集中在本设备树：

- QCA6390 内核驱动、固件与配置文件；
- CNSS / QRTR / IPA 组件；
- `wpa_supplicant` 的 init 服务、`wpa_cli` wrapper 与 `dhcptool`（`kona-dhcptool.sh`）DNS wrapper；
- DHCP / 云挂载所需的 `libnetutils.so`、`fox_cloud_mount_rclone`、`fox_cloud_mount_fusermount3` 与 `busybox` 等 recovery 组件。

> **重要口径**：本分支的 supplicant 使用**未修改的 AOSP `wpa_supplicant_8`**，**没有 WPA3 兼容补丁**。WPA3 SAE 能力来自标准 supplicant 配置（`pmf=1`、`sae_pwe=2`），并已在真机上验证过关联与 DHCP，详见第 6 章。

### 1.1 维护原则
1. **只补缺失件**：stock 固件里没有、recovery 又确实需要的文件（预编译 `.so`、固件、VINTF 清单、HAL 二进制等）放进 `recovery/root/`，随 recovery ramdisk 打包；不做整目录复制。
2. **预编译二进制必须入库**：`recovery/root/` 下的 blob 不是编译产物，新增后必须 `git add`，否则新克隆的构建会缺件。
3. **先验证再下结论**：涉及 patch level、内核、vendor_boot、槽位组合的改动，必须重新构建并在真机上验证；不要把历史日志当成当前 HEAD 的保证。

## 2. 设备与分支信息
| 项目 | 值 | 依据 |
| --- | --- | --- |
| 设备代号 / 型号 | `munch` / `22021211RC`（Redmi K40S；同平台 POCO F4） | `twrp_munch.mk` |
| SoC / GPU | Qualcomm SM8250（kona）/ Adreno 650 | `BoardConfig.mk` |
| 出厂 API | 31（`PRODUCT_SHIPPING_API_LEVEL := 31`） | `device.mk` |
| 分区方案 | A/B + 动态分区（`qti_dynamic_partitions`） | `BoardConfig.mk` / `device.mk` |
| recovery 位置 | **boot 分区**（recovery-as-boot，无独立 recovery 分区） | `device.mk` 的 `BOARD_USES_RECOVERY_AS_BOOT := true` |
| boot 分区大小 | `201326592` B（192 MiB） | `BoardConfig.mk` |
| 内核 | 预编译 `prebuilt/Image`，**50628624 B**，不参与源码编译 | `BoardConfig.mk` / 文件本身 |
| 内核版本串 | `4.19.157-perf-ge7d64d2c1baa` | `prebuilt/Image` 内嵌字符串 |
| 加密方式 | FBE（metadata encryption，fscrypt policy v2 + wrapped key） | `recovery.fstab` / `device.mk` |
| 设备树分支 | `fox_16.0_wifi` | Git 分支 |
| Recovery 来源 | OrangeFox `fox_16.0` 清单 + 局部清单扩展 `bootable/Recovery` 到 `fox_16.0_wifidev` | `fox_16.0_wifi.xml` |
| supplicant | 未修改的 AOSP `wpa_supplicant_8`，无 WPA3 兼容补丁 | 分支设计口径 |

### 2.1 关键构建参数
| 参数 | 值 | 说明 |
| --- | --- | --- |
| `TARGET_BOARD_PLATFORM` | `kona` | Qualcomm SM8250 平台名 |
| `BOARD_BOOT_HEADER_VERSION` | `3` | recovery-as-boot 使用的 boot 镜像头版本 |
| `BOARD_BOOTIMAGE_PARTITION_SIZE` | `201326592` B | boot 分区大小 |
| `BOARD_VENDOR_BOOTIMAGE_PARTITION_SIZE` | `100663296` B | vendor_boot 分区大小 |
| `prebuilt/vendor_boot.img` | `1622016` B | stock munch vendor_boot 基线 |
| `BOARD_SUPER_PARTITION_SIZE` | `9126805504` B | 动态分区 super 大小 |
| `PLATFORM_VERSION` | `99.87.36` | 仅用于生成 recovery 构建属性，不代表真实系统版本 |
| `PLATFORM_SECURITY_PATCH` / `VENDOR_SECURITY_PATCH` | `2099-12-31` | FBE metadata 解密所需的构建期 patch level 覆盖 |

### 2.2 分支关系
`fox_16.0_wifi` = OrangeFox `fox_16.0` 清单 + 局部清单把 `bootable/Recovery` 指向 `fox_16.0_wifidev`。设备树自身仍负责板级配置、分区表、init 服务、WLAN 组件和 ramdisk 覆盖层；上游分支升级后需重新构建并复测 WLAN 页面。

## 3. 功能特性
| 功能 | 状态 / 说明 |
| --- | --- |
| OrangeFox Recovery 16.0 界面 | `TW_THEME := portrait_hdpi`，120 Hz 帧率，支持多语言 |
| recovery-as-boot | recovery ramdisk 打包进 `boot.img`，与 Android 的 boot 互斥占用同一槽位 |
| A/B + 动态分区 | 支持 `slotselect`、`fastbootd`、virtual A/B OTA 相关配置 |
| FBE metadata 解密 | `TW_INCLUDE_CRYPTO`、`TW_INCLUDE_CRYPTO_FBE`、`TW_INCLUDE_FBE_METADATA_DECRYPT` 全开 |
| QTI 安全服务 | qseecomd、keymaster 4.0、gatekeeper 1.0 由 recovery init 自行声明 |
| WLAN（QCA6390） | OrangeFox WLAN 页面按需启动；WPA3 SAE 已实测可关联并取得 DHCP 地址；`kona-dhcptool.sh` 同步写入 `/etc/resolv.conf`，配合 `FOX_USE_BUSYBOX_BINARY=1` 与 `rclone`/`fusermount3` 支撑联网测试与 NAS 挂载 |
| MTP / ADB / fastbootd | `TW_EXCLUDE_DEFAULT_USB_INIT := true` 避免与内置 `init.rc` 冲突；`init.recovery.usb.rc` 默认开启无鉴权 ADB，支持 `mtp` / `mtp,adb` 与 `none` 清理 |
| USB OTG | `twrp.flags` 中固定 `vfat`，避免无介质时请求不存在的 `fs-auto` 模块；插盘场景仍建议实测 |
| 触摸 | FocalTech 固件随 ramdisk 提供，`postrecoveryboot.sh` 在主界面前等待固件任务（最多 20 秒） |
| 振动 | 自带 `kona-recovery-haptics` HIDL 1.2 服务，通过 Awinic `awinic_haptic` sysfs 提供基础点击振动 |
| 电池 / 温控 | 自带 `kona-recovery-health` AIDL 4 Health HAL（避免每秒查询 AIDL 失败刷屏）；`TW_CUSTOM_CPU_TEMP_PATH` 指向 `thermal_zone1`（`cpu-0-0-usr`） |
| 手电筒 | `fox_munch.mk` 显式指定 `OF_FL_PATH1`/`OF_FL_PATH2` 为 `/sys/class/leds/led:torch_0` 与 `/sys/class/leds/led:switch_0`，避免命中默认 `flashlight` 节点 |
| 备份 / 分区工具 | 快速备份列表 `/boot;/data;`，启用分区工具与 `dmctl` |
| 设置持久化 | `OF_SETTINGS_ROOT_DIRECTORY := /persist` 与 `OF_ALLOW_EARLY_SETTINGS_LOAD := 1`，开机提前读取设置并避开 `/data` 状态影响；格式化 Data 后自动清理 `/metadata`；`recovery.fstab` 中 `/data` 已去掉 `checkpoint=fs`，避免 recovery 下以 `checkpoint=disable` 挂载导致 MTP/拷入文件重启回滚（Android OS 仍使用系统自身的 vendor fstab） |

> **FDE 不支持**：TWRP/OrangeFox 16.0 的 FDE 解密路线未纳入本树，本设备树只保留 FBE。若遇到 FDE 设备或旧固件，请先确认上游支持情况，不要套用本文的 FBE 结论。

## 4. 快速开始
### 4.1 环境要求
- Linux x86_64 构建机（Ubuntu 20.04/22.04 或同等环境），满足 AOSP/OrangeFox 16.0 的常规依赖；
- 已安装 `repo`、Git、Python、JDK、常见编译工具链；
- 充足的磁盘空间（源码树 + `out/` 通常需要数百 GB，按实际源码大小准备）；
- 设备端使用对应版本的 `fastboot` / `adb`。

### 4.2 获取源码并构建
```bash
# 1. 初始化 OrangeFox 16.0 清单
repo init --depth=1 -u https://gitlab.com/OrangeFox/Manifest.git -b fox_16.0
# 2. 克隆本设备树到 device/xiaomi/munch
git clone -b fox_16.0_wifi <仓库地址> device/xiaomi/munch
# 3. 安装局部清单，让 bootable/Recovery 使用 fox_16.0_wifidev
mkdir -p .repo/local_manifests
cp device/xiaomi/munch/fox_16.0_wifi.xml .repo/local_manifests/
# 4. 同步源码
repo sync -c -j4 --no-clone-bundle --no-tags
# 5. 构建
export FOX_BUILD_DEVICE=munch
source build/envsetup.sh
lunch twrp_munch-bp2a-eng
mka bootimage
```

产物位于 `out/target/product/munch/`。`mka bootimage` 保证生成 `boot.img`；`vendor_boot.img` 需另行执行 `mka vendorbootimage` 才会出现在 `out/target/product/munch/`，否则请使用 `prebuilt/vendor_boot.img`。OrangeFox 的打包流程还可能生成带版本号的 IMG 和安装 ZIP（是否生成、文件名以实际构建配置为准）。

`FOX_*` 变量在 `vendorsetup.sh` 中按 `FOX_BUILD_DEVICE=munch` 导出，`OF_*` 变量在 `fox_munch.mk` 中定义并由 `BoardConfig.mk` 加载。修改这些变量后需要重新 `source build/envsetup.sh` 并重新 lunch。

### 4.3 临时启动（不写分区）
```bash
fastboot boot out/target/product/munch/boot.img
```

`fastboot boot` 只影响本次启动，不写入任何分区。它仍会使用设备**当前槽位**的 `vendor_boot`，因此适合先验证当前 ROM 的 `vendor_boot`、触摸和 FBE 解密是否符合预期。

> 在未验证的 vendor_boot 组合上，`fastboot boot` 也可能卡在第一屏。建议先在已知可启动的组合上验证，再决定是否 `fastboot flash`。如果设备卡住，长按电源键重启进入 bootloader，不要在不了解槽位状态时盲目刷写。

### 4.4 刷入（持久写入）
```bash
# 查看当前槽位
fastboot getvar current-slot
# 只刷 boot（recovery-as-boot 的核心操作）
fastboot flash boot out/target/product/munch/boot.img
# 如需要干净的 stock vendor_boot 基线，再刷预编译镜像
fastboot flash vendor_boot prebuilt/vendor_boot.img
```

刷入时的硬性边界：

1. **A/B 槽位**：`fastboot flash boot` 默认写入当前活动槽；如果要刷到另一个槽，先 `fastboot --set-active=a` 或 `fastboot --set-active=b`，并确认目标槽与恢复 Android 时使用的槽位一致。
2. **recovery-as-boot 不能与 Android 同槽共存**：Android 需要 ROM 自己的 `boot` + `vendor_boot`；OrangeFox 需要本树的 `boot.img`。实际可行的做法是双槽：一个槽放 Android，另一个槽放 OrangeFox，通过 `fastboot --set-active=a|b` 切换。
3. **vendor_boot 组合要谨慎**：本树的 `boot.img` 已针对「recovery 式 vendor_boot」做兼容，但真正的 Android vendor ramdisk（带另一套 `/vendor/lib/modules`）不保证 ABI 兼容；遇到这类组合优先配 stock `vendor_boot.img`。任何未验证的组合都不要做绝对承诺。
4. **刷回 Android**：把目标槽的 `boot` 和 `vendor_boot` 恢复为 ROM 对应镜像，并确认 `vbmeta` 状态；不要在 recovery 槽上直接期待 Android 启动。

## 5. 仓库结构
```
.
├── Android.mk / AndroidProducts.mk   构建入口、产品注册与 BOARD_RECOVERY_IMAGE_PREPARE 钩子
├── BoardConfig.mk / device.mk        板级与产品配置（平台、内核、分区、AVB、加密、recovery 库）
├── twrp_munch.mk / fox_munch.mk      lunch 目标与 OrangeFox 配置（维护者、WLAN、设置目录）
├── vendorsetup.sh / system.prop      构建环境变量与 recovery 属性
├── fox_16.0_wifi.xml                 局部清单（bootable/Recovery → fox_16.0_wifidev）
├── prebuilt/                         Image（50628624 B）、vendor_boot.img（1622016 B）
├── haptics/                          kona-recovery-haptics（HIDL 1.2 振动服务）
├── health/                           kona-recovery-health（AIDL 4 Health HAL 服务）
└── recovery/root/                    recovery ramdisk 覆盖层
    ├── init.recovery.qcom.rc         挂载链、QTI 安全服务、WLAN 服务与属性门
    ├── init.recovery.usb.rc          USB gadget / MTP（与内置 init.rc 互补，默认开启 ADB）
    ├── system/bin/                   cnss-daemon、qrtr-ns、wifi-start.sh、wifi-cnss-start.sh、
    │                                 kona-wpa-cli.sh、kona-dhcptool.sh、postrecoveryboot.sh
    ├── system/etc/                   recovery.fstab、twrp.flags、task_profiles.json、event-log-tags、
    │                                 init/（boot-service 阴影）、vintf/（framework + kona-health.xml）、firmware/
    ├── system/lib/modules/           qca_cld3_qca6390.ko
    ├── system/lib64/wifi/            QMI/QRTR/CNSS 用户态库
    ├── twres/images/Default/About/   维护者头像资源
    └── vendor/                       bin（qseecomd/keymasterd/HAL）、etc（ueventd/vintf/wifi）、
                                      firmware、firmware_mnt/image、lib64
```

补充说明：

- `stock/` 与 `log/` 是本地调试素材，已被 `.gitignore` 忽略，不属于仓库交付内容；根目录临时解包产物 `/kernel` 与 `/*.cpio` / `/*.img` 同样被忽略，不要用 `git clean -fdx` 清理工作树。
- `.gitattributes` 强制文本文件 `eol=lf`，并把 `*.bin`、`*.so`、`*.img`、`*.apk`、`*.ko`、`*.png`、`prebuilt/Image`、`cnss-daemon`、`qrtr-ns`、`ipa_*`、`recovery/root/vendor/firmware_mnt/image/**`、`recovery/root/vendor/bin/**` 标为 binary，避免 Windows 检出时改坏预编译文件。
- `recovery/root/` 目前约有 100 多个文件，其中相当一部分是无扩展名的预编译二进制，新增时不要忘记 `git add`。

## 6. WLAN 实现
### 6.1 设计目标
本设备树不搬整套 Android Wi-Fi 框架，而是让 **OrangeFox WLAN 页面**在 recovery 内完成：加载 QCA6390 驱动/固件 → 拉起 CNSS/QRTR/IPA → 启动 `wpa_supplicant` → 由 `wpa_cli`/`dhcptool` 完成扫描、关联和 DHCP。`fox_munch.mk` 的 `OF_ENABLE_WLAN := 1` 打开 OrangeFox 的 WLAN 支持；`fox_16.0_wifidev` 提供页面和客户端；设备树提供内核与用户态组件，两者通过 `sys.fox.wlan.up` 和 `/tmp/recovery/sockets` 衔接。

### 6.2 启动链路
```
OrangeFox WLAN 页面
  └─ setprop sys.fox.wlan.up 1
       └─ init: on property:sys.fox.wlan.up=1 → start wifi-prepare；setprop sys.fox.wlan.up 0
            └─ wifi-start.sh
                 ├─ 检查 /firmware/image/qca6390/amss20.bin（若未挂载则尝试只读挂载当前槽位 modem）
                 ├─ 创建 WCNSS_qcom_cfg.ini 软链，写 /dev/ipa，start wifi-qrtr & wifi-cnss 并等待就绪
                 ├─ insmod /system/lib/modules/qca_cld3_qca6390.ko
                 ├─ 等待 /sys/class/net/wlan0（60 × 0.25 s = 15 s）
                 ├─ 创建 /tmp/recovery/sockets（属组 wifi、0770）
                 └─ start wpa_supplicant
```

其中 `wifi-cnss` 服务带有独立的 mount namespace：`wifi-cnss-start.sh` 先把 `/data` 临时替换为 tmpfs，再启动 `cnss-daemon -n -l`，目的是即使 Android 的 `/data` 已经挂载，CNSS 的校准数据和 socket 也保持在内存中，不被真实 `/data` 覆盖。

### 6.3 关键文件与服务
| 文件 / 服务 | 路径或定义 | 作用 |
| --- | --- | --- |
| QCA6390 驱动 | `recovery/root/system/lib/modules/qca_cld3_qca6390.ko` | 由 `wifi-start.sh` 用 `insmod` 加载 |
| WCNSS 配置 / IPA 固件 | `recovery/root/system/etc/firmware/wlan/qca_cld/qca6390/WCNSS_qcom_cfg.ini`、`ipa_fws.*`、`ipa_uc.*` | WCNSS 配置通过软链被驱动读取；IPA 固件供 IPA 驱动初始化 |
| `wifi-start.sh` | `recovery/root/system/bin/wifi-start.sh` | 总启动脚本：固件检查与补挂、IPA、CNSS/QRTR 就绪等待、驱动、等待 wlan0（15 s）、启动 supplicant |
| `wifi-cnss-start.sh` | `recovery/root/system/bin/wifi-cnss-start.sh` | 在私有 mount namespace 中启动 `cnss-daemon` |
| `kona-wpa-cli.sh` | `recovery/root/system/bin/kona-wpa-cli.sh` | 带 `-i <iface> -p <dir>` 调用且 WLAN 启动或 `wpa_supplicant` 激活时等待控制 socket 就绪（最多 16 s），否则立即转给 `wpa_cli.real` |
| `kona-dhcptool.sh` | `recovery/root/system/bin/kona-dhcptool.sh` | 包装 `/system/bin/dhcpdbg`，拿到租约后同步设置 `net.<iface>.*` 并原子写入 `/etc/resolv.conf` |
| `wpa_supplicant` 服务 | `init.recovery.qcom.rc` 的 `service wpa_supplicant` | 以 `-Dnl80211 -i wlan0 -O/tmp/recovery/sockets` 启动 |
| 用户态库 | `recovery/root/system/lib64/wifi/*.so` | QRTR、QMI、CNSS 等库；服务通过 `LD_LIBRARY_PATH=/system/lib64/wifi` 查找 |
| `wpa_supplicant.conf` | `recovery/root/vendor/etc/wifi/wpa_supplicant.conf` | `ctrl_interface`、`pmf=1`、`sae_pwe=2` 等 |
| `libnetutils.so` / `busybox` / NAS | `device.mk` 与 `vendorsetup.sh` | `dhcpdbg` 依赖 `libnetutils.so`；`FOX_USE_BUSYBOX_BINARY=1` 支撑联网测试；`fox_cloud_mount_rclone` 与 `fox_cloud_mount_fusermount3` 支撑 NAS |

`init.recovery.qcom.rc` 中的三个关键服务名称为：

- **`wifi-prepare`**：执行 `wifi-start.sh` 的总入口；
- **`wifi-qrtr`**：启动 `/system/bin/qrtr-ns -f`；
- **`wifi-cnss`**：启动 `wifi-cnss-start.sh`，再 exec `cnss-daemon`。

> 命名必须保持一致：`wifi-start.sh` 通过 `setprop ctl.start wifi-qrtr` / `wifi-cnss` 拉起服务；服务名改动时同步 `init.recovery.qcom.rc` 与 `wifi-start.sh`，脚本名改动时同步 `Android.mk` 的 `BOARD_RECOVERY_IMAGE_PREPARE`。

### 6.4 wpa_cli 与 dhcptool wrapper
OrangeFox 在启动 supplicant 后的首次命令（`STATUS` 或 `SCAN`）可能早于控制 socket 创建，而上游 `orangefox.mk` 默认将 `/system/bin/dhcptool` 软链到 AOSP `dhcpdbg`（仅设置 `net.<iface>.dns1`/`dns2`，不生成 `/etc/resolv.conf`）。由于 `Android.mk` 在 `bootable/recovery/orangefox.mk` 之后解析，设备树在 `Android.mk` 的 `BOARD_RECOVERY_IMAGE_PREPARE` 中幂等完成替换：

```make
rm -f "$(TARGET_RECOVERY_ROOT_OUT)/system/bin/dhcptool" && \
    cp -fp "$(DEVICE_PATH)/recovery/root/system/bin/kona-dhcptool.sh" "$(TARGET_RECOVERY_ROOT_OUT)/system/bin/dhcptool" && \
    rm -f "$(TARGET_RECOVERY_ROOT_OUT)/system/bin/kona-dhcptool.sh" && \
    chmod 0755 "$(TARGET_RECOVERY_ROOT_OUT)/system/bin/dhcptool";
cp -fp "$(TARGET_OUT_VENDOR_EXECUTABLES)/wpa_cli" "$(TARGET_RECOVERY_ROOT_OUT)/system/bin/wpa_cli.real" && \
    cp -fp "$(DEVICE_PATH)/recovery/root/system/bin/kona-wpa-cli.sh" "$(TARGET_RECOVERY_ROOT_OUT)/system/bin/wpa_cli" && \
    rm -f "$(TARGET_RECOVERY_ROOT_OUT)/system/bin/kona-wpa-cli.sh" && \
    chmod 0755 "$(TARGET_RECOVERY_ROOT_OUT)/system/bin/wpa_cli" "$(TARGET_RECOVERY_ROOT_OUT)/system/bin/wpa_cli.real";
```

也就是说：源码里的 `kona-wpa-cli.sh` 与 `kona-dhcptool.sh` 在镜像内分别安装为 `/system/bin/wpa_cli` 与 `/system/bin/dhcptool`，上游原生二进制分别是 `wpa_cli.real` 与 `dhcpdbg`。因直接从 `$(DEVICE_PATH)` 拷贝并清理临时文件，增量构建可重复执行。

### 6.5 WPA3 与已知边界
- `wpa_supplicant.conf` 使用 `pmf=1`、`sae_pwe=2`，标准 AOSP supplicant 可以处理 WPA3-SAE。
- **本分支没有 WPA3 兼容补丁**；如果替换 supplicant、切换 Recovery 分支或更换驱动固件，必须重新验证 WPA3 关联和 DHCP。
- 已实测 WPA3 SAE 可完成关联并获得 DHCP 地址，但具体 AP、频段和驱动固件组合仍以实际设备为准。
- 缺少 `wlan_mac.bin` 时，QCA6390 初始化可能等待约 12 秒并生成随机 MAC，不同启动之间可能变化；`wifi-start.sh` 已将 `wlan0` 等待时间放宽至 15 秒，因此这不属于启动脚本死循环。
- `vendorsetup.sh` 已启用 `FOX_USE_BUSYBOX_BINARY=1` 且 `kona-dhcptool.sh` 会写入 `/etc/resolv.conf`，WLAN 页面的「测试联网/DNS」按钮可直接调用 `busybox ping` 探测连通性与域名解析。

## 7. 关键技术
### 7.1 recovery-as-boot 与 boot 镜像头
- `device.mk` 设置 `BOARD_USES_RECOVERY_AS_BOOT := true`、`ENABLE_VIRTUAL_AB := true`、`AB_OTA_UPDATER := true`。
- `BoardConfig.mk` 使用 `BOARD_BOOT_HEADER_VERSION := 3`，并通过 `BOARD_MKBOOTIMG_ARGS += --header_version $(BOARD_BOOT_HEADER_VERSION)` 传给 `mkbootimg`。
- 内核使用预编译 `prebuilt/Image`（`TARGET_PREBUILT_KERNEL`），不编译 `kernel/xiaomi/munch`；`BOARD_KERNEL_CMDLINE` 为空，设备相关参数由 TWRP/OrangeFox 追加。
- `device.mk` 设置 `PRODUCT_BUILD_VENDOR_BOOT_IMAGE := false`，保留预编译 `prebuilt/vendor_boot.img`，避免构建系统重新生成一个内容不匹配的 vendor_boot。
- `prebuilt/vendor_boot.img` 为 stock munch 的基线镜像（1,622,016 B），构建时按 96 MiB 分区大小处理。它的 vendor ramdisk 很小，主要用于 first-stage fstab；真正的兼容性处理见 7.7。

### 7.2 FBE metadata 解密（本树最关键的修复）
**症状**：TWRP/OrangeFox 能看到 `/metadata`，但报 `I:Unable to decrypt metadata encryption`，`/data` 无法挂载。

**原因**：Keymaster 4.0 的 QTI HAL（`libqtikeymaster4.so`）在解密 metadata key blob 时，会把 blob 中的 `OS_PATCHLEVEL`、`VENDOR_PATCHLEVEL` 与构建属性比较；stock ROM 写入的 key blob 可能要求比默认 recovery 属性更新的 patch level。当属性偏旧时，TA 返回 `KEY_REQUIRES_UPGRADE`（-62）或 `INVALID_ARGUMENT`（-38），最终表现为 metadata 解密失败。

**修复**：`BoardConfig.mk` 的 Encryption 节设置：

```make
PLATFORM_VERSION := 99.87.36
PLATFORM_VERSION_LAST_STABLE := $(PLATFORM_VERSION)
PLATFORM_SECURITY_PATCH := 2099-12-31
VENDOR_SECURITY_PATCH := $(PLATFORM_SECURITY_PATCH)
```

生成出的 recovery 属性为 `ro.build.version.release=99.87.36`、`ro.build.version.security_patch=2099-12-31`、`ro.vendor.build.security_patch=2099-12-31`。

远未来的 patch level 会让 Keymaster 在 TEE 内做一次性的 key blob 升级，从而通过 metadata 解密。**注意**：这只是构建期属性，不代表设备真实补丁级别；`BOOT_PATCHLEVEL` 来自 bootloader / boot 镜像头，不能靠改属性解决。换上游清单或换构建分支后，必须重新全量构建并用 `getprop` 复核这些值是否仍然生效（上游 AOSP 对部分变量有 `ifdef + $(error)` 守卫，不能假设行为不变）。

其他 FBE 相关配置：

- `TW_SKIP_ADDITIONAL_FSTAB := true`：避免 ROM fstab 的 F2FS `age_extent_cache` 等新选项传给原厂 4.19 内核；保留 `recovery.fstab` 中 `inlinecrypt` 和 wrapped key 参数，并刻意移除 `/data` 上的 `checkpoint=fs`：当当前槽位未被 Android OS 标记为 `successful` 时，recovery 内 `fs_mgr` 若见到 `checkpoint=fs` 会追加 `checkpoint=disable` 挂载 `/data`，且 recovery 不会提交 checkpoint，导致在 recovery 期间经 MTP / `adb push` 写入 `/sdcard`（`/data/media/0`）或 `/data` 的文件在重启后被 F2FS 回滚丢失（Android OS 仍使用 `/vendor/etc/fstab.qcom`，OTA checkpoint 不受影响）。
- `TW_USE_FSCRYPT_POLICY := 2`：Android 13 固件的 fscrypt policy v2；TWRP 只有取值恰好为 `1` 时才选 v1。
- 备份 key blob：在刷回官方系统或改回官方 boot 之前，建议自行备份 `/metadata/vold/metadata_encryption/` 下的 key blob，避免不可逆的升级影响。

### 7.3 QTI 安全服务（qseecomd / keymaster / gatekeeper）
recovery 不会导入 stock 的 `vendor/etc/init/*.rc`，因此这些服务必须在 `recovery/root/init.recovery.qcom.rc` 中重新声明：

| 服务 | 作用 | 关键配置 |
| --- | --- | --- |
| `vendor.qseecomd` | QSEECom 守护进程 | `class core`，`on fs` 末尾启动；启动前等待 `/dev/qseecom` 与 `ssd` 节点 |
| `vendor.keymasterd` | 保持 keymaster TA 常驻 | `class core`，`disabled`，由属性门拉起 |
| `keymaster-4-0` | Keymaster 4.0 HIDL HAL | 必须声明 `interface android.hardware.keymaster@4.0::IKeymasterDevice default` |
| `gatekeeper-1-0` | Gatekeeper 1.0 HIDL HAL | 必须声明 `interface android.hardware.gatekeeper@1.0::IGatekeeper default` |

启动属性门：

```
on property:hwservicemanager.ready=true && property:vendor.sys.listeners.registered=true
    start gatekeeper-1-0
    start keymaster-4-0
    start vendor.keymasterd
```

`vendor.sys.listeners.registered` 由 qseecomd 自己设置；如果缺少这道门，HAL 会在 QSEE 就绪前调用 `QSEECom_start_app` 并崩溃重启。

其他要点：`on early-init` 把 `/vendor/lib64` bind 到 `/vendor_lib64`，防止后续挂载真实 vendor 分区后遮蔽安全库（`LD_LIBRARY_PATH` 中 `/vendor_lib64` 必须排在 `/vendor/lib64` 前面）；`on fs` 放开 `/dev/qseecom` 和 `/dev/ion` 权限，否则 QSEECom 的 listener 注册与 `start_app` 会失败。`libion.so` 与 `libnetutils.so` 由 `device.mk` 的 `RECOVERY_LIBRARY_SOURCE_FILES` 带入 recovery，分别支撑 ION 共享缓冲和 DHCP。keymaster TA 不在 modem 分区，而在 `keymaster_a` 分区的签名镜像中；树里以拆分 MBN 形式放在 `recovery/root/vendor/firmware_mnt/image/`（共 27 个文件），`libkeymasterdeviceutils.so` 硬编码搜索该目录。`on fs` 还写入 `force_sysfs_fallback 1`，并由 `ueventd.rc` 的 `firmware_directories /firmware/image/` 兜底。另外 `system.prop` 显式设置了 `ro.hardware.bootctrl=qti`，`device.mk` 打包 `kona-recovery-health`（AIDL 4 Health HAL）以及精简后的 VINTF 清单（`system/etc/vintf/manifest.xml`、`system/etc/vintf/manifest/kona-health.xml`、`vendor/etc/vintf/manifest.xml`）。

### 7.4 persist 与设置持久化
当前路径：`twrp.flags` 声明 `/persist`（ext4，`/dev/block/bootdevice/by-name/persist`）；`fox_munch.mk` 设置 `OF_SETTINGS_ROOT_DIRECTORY := /persist`、`OF_ALLOW_EARLY_SETTINGS_LOAD := 1`、`OF_WIPE_METADATA_AFTER_DATAFORMAT := 1`，`vendorsetup.sh` 同步导出 `FOX_SETTINGS_ROOT_DIRECTORY=/persist` 与 `FOX_ALLOW_EARLY_SETTINGS_LOAD=1`。这样设置写入真实 persist 分区，开机在解密界面即可提前加载语言/亮度并避免二次重载主题；格式化 Data 时也会同步清理 `/metadata`；主题等杂项仍使用 `/sdcard/Fox`（`recovery.fstab` 已去除 `/data` 的 `checkpoint=fs` 以防重启回滚）。

> **历史方案说明**：早期 TWRP-only 版本还曾在 `on fs` 中把 persist 挂到 `/persist`，再 bind 到 `/mnt/vendor/persist`，以满足 TWRP 的 `TW_PERSIST_DIR=/mnt/vendor/persist/TWRP`。当前 OrangeFox 已通过自身分区表处理 `/persist`，`init.recovery.qcom.rc` 中不再保留这段 bind。若将来回退到不自带 persist 处理的 TWRP，或某个组件重新依赖 `/mnt/vendor/persist`，可按「真分区挂 `/persist` → bind 到 `/mnt/vendor/persist`」的方式恢复，并验证 TWRP 不会在启动时卸载该 bind。

### 7.5 modem / firmware 挂载
`modem` 是 **slotselect** 分区，真实节点是 `modem${ro.boot.slot_suffix}`（即 `modem_a` / `modem_b`），不存在裸 `by-name/modem` 节点。`init.recovery.qcom.rc` 的 `on fs` 因此写：

```
wait /dev/block/bootdevice/by-name/modem${ro.boot.slot_suffix} 60
mkdir /firmware 0755 root root
mount vfat /dev/block/bootdevice/by-name/modem${ro.boot.slot_suffix} /firmware ro shortname=lower
```

60 秒只是余量，节点出现后 `wait` 立即返回。`twrp.flags` 的 `/firmware` 与 `recovery.fstab` 的 `/vendor/firmware_mnt` 都带 `slotselect`，让 TWRP/OrangeFox 能自行解析。`/firmware/image/qca6390/amss20.bin` 是 WLAN 启动脚本检查的 QCA6390 固件路径。

### 7.6 触摸固件（focaltech_ts_fw.bin）
- 文件位置：`recovery/root/vendor/firmware/focaltech_ts_fw.bin`，大小 **113092 B**，SHA-256 为 `8baf73fd6221605ef815646b3c08c1c6e16566c71f41f0cf0c8cb371cb1ff0e1`；来源是从当前 `prebuilt/Image`（50628624 B）偏移 `0x2E8FB60` 处提取，与内核内嵌固件**逐字节相同**。
- 为什么必须提供：FTS 驱动请求失败时会回退到内核内置固件；若内嵌固件与面板版本不一致，驱动可能整片擦写重刷面板，表现为进入 recovery 后长时间无触摸。
- `postrecoveryboot.sh` 在主界面前检查 `dmesg` 中的 `fts_fwupg_work` 状态；若固件任务仍在运行，最多等待 **20 秒**（40 × 0.5 s），超时后允许进入主界面，避免永久卡住。
- **混用自定义内核时的互刷现象**：若真机搭载带不同版本内置固件（如 v21）的自定义内核启动本 recovery（ramdisk 内为 stock v28），驱动会花约 14 秒重刷面板固件，`postrecoveryboot.sh` 会自动等待刷写完成；若频繁在两个不同固件版本间交替启动，每次切换都会触发互刷。
- **换内核后必须重做校验**：替换 `prebuilt/Image` 后，重新提取并替换该固件，确保两者哈希一致；否则不要发布新镜像。校验命令见 8.5。

### 7.7 recovery 式 vendor_boot 兼容
部分 Android 12+ 的 AOSP/LineageOS 系 ROM 会把**自己的 recovery ramdisk** 放进 `vendor_boot`。这种 vendor ramdisk 会额外带来：

- `system/etc/vintf/manifest/boot-service.qti.xml`：一个 `<manifest type="device">` 片段。hwservicemanager 把 `/system/etc/vintf/manifest/` 当作 framework fragment 读取，遇到 device 类型会解析失败并自禁（`hwservicemanager.disabled=true`），所有 HIDL HAL 一起消失。
- `system/etc/init/android.hardware.boot-service.qti.recovery.rc`：声明 AIDL `android.hardware.boot.IBootControl/default`。该服务在 recovery 下无法注册，但 TWRP 的 `BootControlClient::WaitForService()` 会无限等待，导致卡第一屏。

当前设备树的处理：

1. `init.recovery.qcom.rc` 的 `on early-init` 执行 `rm /system/etc/vintf/manifest/boot-service.qti.xml`，在 hwservicemanager 启动前删除 ROM 注入的 device fragment；`Android.mk` 的 `BOARD_RECOVERY_IMAGE_PREPARE` 同时用 `rm -f` 清理增量构建中可能残留的旧 shadow 文件，避免打包清单引用已删除路径。
2. 保留 `recovery/root/system/etc/init/android.hardware.boot-service.qti.recovery.rc` 作为**注释-only 阴影**。boot ramdisk 后解压，同路径覆盖 vendor_boot 的版本，init 不会定义 `vendor.boot-qti`，TWRP 因而回退到本 recovery 自带的 HIDL `boot@1.1` 服务。
3. 对 `system/etc/vintf/manifest/boot-service.qti.xml`，本树不再随 ramdisk 提供 framework 空清单（早期版本曾这样做）；现在由 early-init 直接删除 ROM 注入文件，`Android.mk` 同时清理增量构建的旧 shadow，效果相同且减少一个需要维护的文件。

> 真机验证记录：同一份带上述处理的 `boot.img` 曾在 stock vendor_boot、全量 recovery vendor_boot、a/b 槽的多种组合下进入 OrangeFox，并完成 FBE 解密（历史实测）。这些组合对当前 HEAD 仍需按第 8 章复测；如果遇到真正的 Android vendor ramdisk（带另一套内核模块），优先配 stock `vendor_boot.img`，不要假设模块 ABI 兼容。

### 7.8 振动（HIDL 1.2）
当前分支包含轻量振动实现：`haptics/Vibrator.cpp` 编译为 `kona-recovery-haptics`（独立 `soong_namespace`），注册 `android.hardware.vibrator@1.2::IVibrator/default`，通过 Awinic `awinic_haptic` 的 sysfs（优先 `/sys/bus/i2c/drivers/awinic_haptic/3-005a/`，并回退尝试其他总线）写 `duration` 和 `activate`。`init.recovery.qcom.rc` 在 `hwservicemanager.ready=true` 时启动服务并声明 HIDL interface（非 oneshot）；`BoardConfig.mk` 设置 `TW_SUPPORT_INPUT_1_2_HAPTICS := true`，`vendor/etc/vintf/manifest.xml` 声明对应 HIDL 实例。

限制：只保证基础点击/短振动；复杂的 Xiaomi 命名效果（RTP 波形等）未纳入。

### 7.9 其他关键配置
| 配置 | 作用 |
| --- | --- |
| `TW_FRAMERATE := 120` | recovery 界面 120 Hz |
| `TW_EXCLUDE_APEX := true` | 跳过 recovery 中的 APEX loop 挂载，避免本机内核上的失败挂载 |
| `TW_EXCLUDE_DEFAULT_USB_INIT := true` | 排除默认 USB init，避免与设备树 `init.recovery.usb.rc` 及内置 `init.rc` 冲突 |
| `TW_CUSTOM_CPU_TEMP_PATH` | 指向 `/sys/class/thermal/thermal_zone1/temp`（`cpu-0-0-usr`），避开 `thermal_zone0`（`aoss0-usr`） |
| `BOARD_QTI_DYNAMIC_PARTITIONS_SIZE` | `9122611200`（`super` 减去 4 MiB LP 元数据余量） |
| `TW_BACKUP_EXCLUSIONS := /data/fonts`、`TW_INPUT_BLACKLIST := "hbtp_vm"` | 备份排除字体、屏蔽 `hbtp_vm` 输入设备 |
| `TW_DEFAULT_BRIGHTNESS := 500` / `TW_MAX_BRIGHTNESS := 2047` | 默认与最大亮度 |
| `TW_INCLUDE_NTFS_3G` / `TW_INCLUDE_REPACKTOOLS` / `TW_INCLUDE_RESETPROP` | NTFS、重打包工具、resetprop |
| `TW_INCLUDE_FASTBOOTD` / `TW_HAS_EDL_MODE` | fastbootd 与 EDL 入口 |
| `FOX_USE_BUSYBOX_BINARY=1` 与 `fox_cloud_mount_*` | 打包 `busybox`、`rclone`、`fusermount3`，支持联网测试与 NAS 挂载 |
| `system.prop` 的 `ro.adb.secure=0` | recovery 的 adbd 不要求 RSA 授权；这是维护便利，代价是能接触 recovery 的主机可直接 shell |
| `system.prop` 的 `ro.hardware.bootctrl=qti` / `vendor.gatekeeper.disable_spu=true` | 显式声明 QTI bootctrl 与无 SPU 下的 gatekeeper 开关 |
| `.gitattributes` | 文本文件 LF、二进制文件显式标记（含无扩展名二进制与 `*.png`），避免 Windows 检出损坏预编译件 |

## 8. 验证清单
### 8.1 构建产物
```bash
ls -l out/target/product/munch/boot.img prebuilt/vendor_boot.img    # vendor_boot 用预编译基线
python3 system/tools/mkbootimg/unpack_bootimg.py --boot_img out/target/product/munch/boot.img --out /tmp/boot | grep -i 'command line'
# 期望输出包含 command line args: twrpfastboot=1；magiskboot unpack 会显示 CMDLINE [ twrpfastboot=1]
```

### 8.2 启动、FBE 与 persist
```bash
adb shell getprop ro.build.version.security_patch        # 2099-12-31
adb shell getprop ro.vendor.build.security_patch         # 2099-12-31
adb shell getprop ro.bootimage.build.version.release     # 99.87.36（构建属性；ro.build.version.release 会被 OrangeFox 探测后改为 ROM 版本）
adb shell getprop ro.build.version.release_or_codename   # 99.87.36
adb shell mount | grep -E 'persist|firmware'
adb shell mount | grep ' /data '                         # 已解密挂载
adb shell ls -l /persist/Fox/                            # 设置目录
adb shell getprop hwservicemanager.ready                 # true
adb shell getprop hwservicemanager.disabled              # 空
adb shell "getprop | grep '^\[init\.svc\.'"
adb shell "ps -A | grep -E 'keymaster|gatekeeper|boot|health|haptics'"
adb shell test ! -e /system/etc/vintf/manifest/boot-service.qti.xml
adb shell head -1 /system/etc/init/android.hardware.boot-service.qti.recovery.rc
```

### 8.3 WLAN
```bash
adb shell cat /tmp/wifi-start.log
adb shell ls -d /sys/class/net/wlan0
adb shell getprop init.svc.wpa_supplicant
adb shell /system/bin/wpa_cli -i wlan0 -p /tmp/recovery/sockets status
adb shell ifconfig wlan0
adb shell getprop net.wlan0.ipaddress
adb shell cat /etc/resolv.conf
adb shell dmesg | grep -iE 'qca6390|wlan|cnss|ipa'
```

预期：`/tmp/wifi-start.log` 无 `QCA6390 firmware unavailable` / `Timed out waiting for wlan0`；`wpa_cli status` 返回 `wpa_state=COMPLETED` 或 `SCANNING`；`ifconfig wlan0` 与 `net.wlan0.ipaddress` 能看到 DHCP 地址，`/etc/resolv.conf` 含有效 `nameserver`。

### 8.4 触摸、振动与 MTP
```bash
adb shell dmesg | grep -iE 'fts|focaltech|fw version'
adb shell "getprop init.svc.kona-recovery-haptics; getprop init.svc.kona-health; ps -A | grep -E 'haptics|health'"
```

- 触摸：`fw version in tp` 与 `host` 一致，且没有长时间重刷；
- 振动：界面点击应触发基础振动；
- MTP：Windows 应能枚举 MTP 并打开 Internal Storage；`E:[MTP] Failed to start usb driver!` 按第 9 章处理。

### 8.5 触摸固件一致性（换内核后必做）
```bash
sha256sum recovery/root/vendor/firmware/focaltech_ts_fw.bin
# 期望 8baf73fd6221605ef815646b3c08c1c6e16566c71f41f0cf0c8cb371cb1ff0e1
python3 - <<'PY'
import hashlib, pathlib
tree = pathlib.Path('recovery/root/vendor/firmware/focaltech_ts_fw.bin').read_bytes()
img = pathlib.Path('prebuilt/Image').read_bytes()
target = hashlib.sha256(tree).hexdigest()
hits, start = [], 0
while True:
    i = img.find(tree[:16], start)
    if i < 0:
        break
    hits.append(i); start = i + 1
print('candidates:', [hex(h) for h in hits])
for h in hits:
    if hashlib.sha256(img[h:h+len(tree)]).hexdigest() == target:
        print('EXACT MATCH at', hex(h))
PY
```

当前 `prebuilt/Image`（50628624 B）中恰有 1 处匹配，位于 `0x2E8FB60`；换内核后必须重新执行。

## 9. 已知问题与限制
1. **缺少 `wlan_mac.bin` 时随机 MAC**：QCA6390 初始化可能等待约 12 秒并生成随机 MAC，不同启动之间可能变化。若需要固定 MAC，应补充对应校准文件；文件格式与来源以实际固件为准。
2. **MTP 日志报错但功能可用**：`E:[MTP] Failed to start usb driver!` 在当前构建中是非致命日志，Windows 仍可枚举 MTP 并访问 Internal Storage。若同时出现 USB 完全不枚举，再按 USB gadget / `sys.usb.config` 排查。
3. **大量 SELinux permissive denial**：recovery 运行在 permissive 模式下，`avc: denied` 与 `SELinux : Context ... unmapped` 属于正常噪音；不要仅凭这些日志判断功能失败。
4. **FDE 不支持**：本树只走 FBE 路线；FDE 设备不在当前支持范围。USB OTG 插盘也尚未持续现场验证：`twrp.flags` 已把 `/usb_otg` 固定为 `vfat`，实际兼容性仍以插入介质测试为准。
5. **build 属性不是设备事实**：`PLATFORM_VERSION=99.87.36`、`PLATFORM_SECURITY_PATCH=2099-12-31` 只用于 recovery 构建和 Keymaster 比较，不代表系统真实版本或安全补丁级别。

## 10. 排障
### 10.1 日志位置
| 来源 | 位置 | 说明 |
| --- | --- | --- |
| OrangeFox/TWRP 主日志 | `/tmp/recovery.log`，界面中也可复制到存储 | 分区解析、挂载、解密 |
| WLAN 启动脚本日志 | `/tmp/wifi-start.log` | QCA6390 固件检查、IPA、驱动、wlan0 等待 |
| 内核日志 | `dmesg` | 分区探测、UFS、FTS 触摸、awinic、WLAN 驱动 |
| Android 日志 | `logcat` | HAL、keystore2、vold、MTP |

### 10.2 关键字速查
| 日志关键字 | 含义 / 处理 |
| --- | --- |
| `Unable to decrypt metadata encryption` | FBE patch level 或 keymaster 链路异常，见 7.2 |
| `KeyMint upgraded ... left unchanged` | TA 在本次运行内升级 key blob，通常是正常现象 |
| `QCA6390 firmware unavailable under /firmware/image` | `/firmware` 未挂载或固件路径不对，检查 7.5 与 modem 槽位 |
| `Timed out waiting for wlan0` | 驱动/固件/IPA/CNSS 未就绪，先看 `/tmp/wifi-start.log` 和 `dmesg` |
| `E:[MTP] Failed to start usb driver!` | 当前已知非致命日志，见第 9 章 |
| `Failed to mount '/firmware'` | `modem` 节点或 `slotselect` 配置问题，见 7.5 |
| `Waited one second for android.hardware.boot.IBootControl/default` | vendor_boot 注入 AIDL boot 服务，见 7.7 |
| `hwservicemanager.disabled=true` | vendor_boot 注入 device VINTF fragment，见 7.7 |
| `Controller freezer is not found` / `Unknown profile action: SetClamps` | recovery task profile 的预期噪音，不影响主要功能 |
| `avc: denied` / `SELinux : Context ... unmapped` | permissive 下的正常噪音，先确认实际功能 |

### 10.3 常见处置顺序
1. **WLAN 无法启动**：先看 `/tmp/wifi-start.log` 是否到达 `Timed out waiting for wlan0`；再看 `ls /firmware/image/qca6390/amss20.bin`、`lsmod`/`dmesg` 中的 `qca_cld3`、`/sys/class/net/wlan0`。确认 `wifi-prepare`、`wifi-qrtr`、`wifi-cnss` 服务名没有被打错。
2. **能扫描但连不上**：用 `wpa_cli -i wlan0 -p /tmp/recovery/sockets status` 看 `wpa_state`；检查 `wpa_supplicant.conf` 的 `pmf` / `sae_pwe`；必要时用 `logcat` 看 supplicant 的关联失败原因。
3. **能连上但无 IP / DNS 不通**：确认 `libnetutils.so` 与 `/system/bin/dhcpdbg` 已打进 recovery，检查 `/system/bin/dhcptool` 是否为 `kona-dhcptool.sh` wrapper 而非指向 `dhcpdbg` 的裸软链，并用 `ifconfig wlan0`、`cat /etc/resolv.conf` 和 `/tmp/dhcptool.log` 排查。
4. **卡第一屏**：检查 `recovery.log` 是否停在 `Processing /etc/recovery.fstab`，以及 `hwservicemanager.disabled`、`Waited one second ...`；对应 7.7 的 vendor_boot 兼容处理。
5. **设置丢失**：确认 `/persist` 已挂载、`OF_SETTINGS_ROOT_DIRECTORY=/persist`，并查看 `recovery.log` 中关于 persist 的错误。

## 11. 维护约定
1. **只改必须改的**：优先在 `recovery/root/` 内补缺失文件或修改 init 配置；不要为了「看起来完整」整目录复制 stock。
2. **二进制入库**：新增 `.so`、固件、HAL、`.ko` 后立刻 `git add`，并在 `.gitattributes` 中确认 binary 标记；漏提交会让别人无法构建。
3. **命名一致**：`kona-wpa-cli.sh`、`kona-dhcptool.sh`、`/system/lib64/wifi`、`wifi-prepare` / `wifi-qrtr` / `wifi-cnss` 是当前命名。改动任意一个时，同步检查 `Android.mk` 的 `BOARD_RECOVERY_IMAGE_PREPARE`、`init.recovery.qcom.rc`、`wifi-start.sh`、`dhcptool` 与 `wpa_cli` wrapper。
4. **不要写重复 sysprop**：不要把 `ro.build.version.security_patch` / `ro.vendor.build.security_patch` 写进 `system.prop`；`post_process_props.py` 会因重复赋值直接让构建失败。patch level 统一在 `BoardConfig.mk` 的 Encryption 节维护。
5. **不要动 boot 头与 vendor_boot 基线**：保持 `BOARD_BOOT_HEADER_VERSION := 3`、`PRODUCT_BUILD_VENDOR_BOOT_IMAGE := false`；改之前先确认 OrangeFox 的运行时读取逻辑。
6. **槽位纪律**：recovery-as-boot 下 Android 与 OrangeFox 不能同槽共存；任何刷写说明都要先确认 `current-slot`，不要假设当前槽位。
7. **内核与触摸固件绑定**：换 `prebuilt/Image` 必须重跑 8.5 的固件一致性校验；不匹配的固件会导致触摸异常或面板重刷。
8. **先构建后发布**：至少完成 `mka bootimage` 并检查产物结构；有条件时按第 8 章逐项真机验证。不要把「历史日志里正常」当成当前 HEAD 的发布依据。
9. **文档同步**：行为、命名、构建参数变化时同步更新本 README；不要恢复旧版的提交流水账结构。不要 `git clean -fdx`，它会删除 `stock/`、`log/` 等本地素材和未跟踪的预编译文件，且无法从仓库恢复。

## 12. 许可证与致谢
- 本仓库采用 **GPL-2.0**，详见 [LICENSE](LICENSE)。
- 感谢以下上游项目和贡献者：
  - [TeamWin/android_device_xiaomi_munch](https://github.com/TeamWin/android_device_xiaomi_munch)：原始设备树；
  - [SebaUbuntu/android_device_generator-twrp](https://github.com/SebaUbuntu/android_device_generator-twrp)：设备树骨架；
  - [TWRP-Test/platform_manifest_twrp_aosp](https://github.com/TWRP-Test/platform_manifest_twrp_aosp)：TWRP 16.0 清单参考；
  - [lingqiqi5211/twrp_device_xiaomi_sm8750](https://github.com/lingqiqi5211/twrp_device_xiaomi_sm8750)：persist 挂载思路；
  - [OrangeFox Recovery](https://gitlab.com/OrangeFox) 的 `fox_16.0_wifidev` 分支：WLAN 版 Recovery。

> **预编译二进制的来源与许可**：`recovery/root/vendor/` 下的 QTI 安全栈（qseecomd、keymasterd、keymaster/gatekeeper HAL、QTI 库）、MBN 分段与两份固件多数随上游设备树导入，部分与本地 stock 转储逐字节相同。它们的逐文件来源、提交和许可尚未全部核实；分发前应按文件补齐来源与许可记录。在完成核实前，本文不对这些 blob 的许可状态作额外断言，也不改变仓库整体的 GPL-2.0 声明。

#
# Copyright (C) 2022 The Android Open Source Project
# Copyright (C) 2022 SebaUbuntu's TWRP device tree generator
#
# SPDX-License-Identifier: Apache-2.0
#

DEVICE_PATH := device/xiaomi/munch

include $(DEVICE_PATH)/fox_munch.mk

# For building with minimal manifest
ALLOW_MISSING_DEPENDENCIES := true

# Architecture
TARGET_ARCH := arm64
TARGET_ARCH_VARIANT := armv8-a
TARGET_CPU_ABI := arm64-v8a
TARGET_CPU_ABI2 :=
TARGET_CPU_VARIANT := generic

TARGET_2ND_ARCH := arm
TARGET_2ND_ARCH_VARIANT := armv7-a-neon
TARGET_2ND_CPU_ABI := armeabi-v7a
TARGET_2ND_CPU_ABI2 := armeabi
TARGET_2ND_CPU_VARIANT := generic
TARGET_BOARD_SUFFIX := _64

# Assert
TARGET_OTA_ASSERT_DEVICE := munch

# Platform
TARGET_BOARD_PLATFORM := kona
PRODUCT_PLATFORM := $(TARGET_BOARD_PLATFORM)
TARGET_BOARD_PLATFORM_GPU := qcom-adreno650

# Kernel
TARGET_KERNEL_ARCH := arm64
TARGET_KERNEL_HEADER_ARCH := $(TARGET_KERNEL_ARCH)
BOARD_KERNEL_IMAGE_NAME := Image
TARGET_PREBUILT_KERNEL := $(DEVICE_PATH)/prebuilt/Image
# OrangeFox reports this value at runtime. device.mk keeps vendor_boot prebuilt.
BOARD_BOOT_HEADER_VERSION := 3
# No device-specific kernel arguments are required here; TWRP appends twrpfastboot=1.
BOARD_KERNEL_CMDLINE :=
# TARGET_KERNEL_SOURCE := kernel/xiaomi/munch
# TARGET_KERNEL_CONFIG := munch_defconfig
BOARD_MKBOOTIMG_ARGS += --header_version $(BOARD_BOOT_HEADER_VERSION)

# Vendor boot
# boot.img carries only the kernel + recovery ramdisk. The vendor_boot partition
# must carry the matching stock munch vendor_boot (the small fstab-only vendor
# ramdisk and the stock DTB). A custom ROM can leave a full Android vendor
# ramdisk there; pairing that with this boot.img makes the kernel hang before USB
# comes up and ABL then marks the slot unbootable (observed on the real device).
# Ship the stock vendor_boot as a prebuilt so 'mka vendorbootimage' emits a
# matching image that can be flashed alongside boot.img.
BOARD_PREBUILT_VENDOR_BOOTIMAGE := $(DEVICE_PATH)/prebuilt/vendor_boot.img
BOARD_VENDOR_BOOTIMAGE_PARTITION_SIZE := 100663296

# AVB
BOARD_AVB_ENABLE := true

# File systems
BOARD_HAS_LARGE_FILESYSTEM := true
BOARD_BOOTIMAGE_PARTITION_SIZE := 201326592
BOARD_SYSTEMIMAGE_PARTITION_TYPE := ext4
BOARD_VENDORIMAGE_FILE_SYSTEM_TYPE := ext4
BOARD_USERDATAIMAGE_FILE_SYSTEM_TYPE := f2fs
TARGET_USERIMAGES_USE_F2FS := true
TARGET_COPY_OUT_VENDOR := vendor

# Dynamic Partiton
BOARD_SUPER_PARTITION_SIZE := 9126805504
BOARD_QTI_DYNAMIC_PARTITIONS_SIZE := 9126805504
BOARD_SUPER_PARTITION_GROUPS := qti_dynamic_partitions
BOARD_QTI_DYNAMIC_PARTITIONS_PARTITION_LIST := system system_ext product vendor odm

# Recovery
TARGET_RECOVERY_PIXEL_FORMAT := RGBX_8888
TARGET_USES_MKE2FS := true
# Drop the old shadow from incremental builds before OrangeFox lists ramdisk files.
BOARD_RECOVERY_IMAGE_PREPARE += rm -f "$(TARGET_RECOVERY_ROOT_OUT)/system/etc/vintf/manifest/boot-service.qti.xml";
# Keep the upstream CLI available behind the first-scan readiness check.
BOARD_RECOVERY_IMAGE_PREPARE += cp -fp "$(TARGET_OUT_VENDOR_EXECUTABLES)/wpa_cli" "$(TARGET_RECOVERY_ROOT_OUT)/system/bin/wpa_cli.real" && \
    mv -f "$(TARGET_RECOVERY_ROOT_OUT)/system/bin/munch-wpa-cli.sh" "$(TARGET_RECOVERY_ROOT_OUT)/system/bin/wpa_cli";

# Encryption
# The stock kernel rejects newer F2FS options from the ROM's fstab.
TW_SKIP_ADDITIONAL_FSTAB := true
BOARD_USES_METADATA_PARTITION := true
BOARD_USES_QCOM_FBE_DECRYPTION := true
# Far-future patch level + version, observed to take effect in the TWRP-16
# build of this tree (log/recovery.log shows ro.build.version.security_patch
# = 2099-12-31 and ro.build.version.release = 99.87.36). These are build-time
# props used to satisfy the Keymaster patch-level comparison during FBE
# metadata decryption (README 5.2); they are NOT the device's real patch
# level. VENDOR_SECURITY_PATCH feeds ro.vendor.build.security_patch via
# build/make/core/sysprop_config.mk. If the upstream manifest/branch changes,
# re-verify that these assignments still win (upstream AOSP guards
# PLATFORM_SECURITY_PATCH with ifdef+$(error) in version_util.mk).
PLATFORM_VERSION := 99.87.36
PLATFORM_VERSION_LAST_STABLE := $(PLATFORM_VERSION)
PLATFORM_SECURITY_PATCH := 2099-12-31
VENDOR_SECURITY_PATCH := $(PLATFORM_SECURITY_PATCH)

# System as root
BOARD_ROOT_EXTRA_FOLDERS := bluetooth dsp firmware persist
BOARD_SUPPRESS_SECURE_ERASE := true

# TWRP Configuration
TW_THEME := portrait_hdpi
RECOVERY_SDCARD_ON_DATA := true
TARGET_RECOVERY_QCOM_RTC_FIX := true
TW_DEFAULT_BRIGHTNESS := 500
TW_MAX_BRIGHTNESS := 2047
TW_FRAMERATE := 120
TW_DEVICE_VERSION := AviderMin
TW_EXTRA_LANGUAGES := true
TW_SCREEN_BLANK_ON_BOOT := true
TW_INPUT_BLACKLIST := "hbtp_vm"
TW_USE_TOOLBOX := true
TW_INCLUDE_NTFS_3G := true
TW_INCLUDE_REPACKTOOLS := true
TW_INCLUDE_RESETPROP := true
TW_INCLUDE_FASTBOOTD := true
TW_HAS_EDL_MODE := true
TW_SUPPORT_INPUT_1_2_HAPTICS := true
# fscrypt policy: Android 13 firmware uses fscrypt policy v2. TWRP 16.0's
# bootable/recovery/libtar/libtar_defaults.go picks v1 only when this is exactly
# "1"; any other value (incl. 2) selects v2, i.e. 2 == default == what we want.
TW_USE_FSCRYPT_POLICY := 2
# Skip APEX loop mounting in recovery. Runtime APEX probes fail on this kernel
# and only add a failed mount attempt before metadata decryption (taro pattern).
TW_EXCLUDE_APEX := true
TW_BACKUP_EXCLUSIONS := /data/fonts

TW_STATUS_ICONS_ALIGN := center
TW_CUSTOM_CPU_POS := "50"
TW_CUSTOM_CLOCK_POS := "340"
TW_CUSTOM_BATTERY_POS := "800"

# TWRP Debug Flags
# TWRP_EVENT_LOGGING := true
TWRP_INCLUDE_LOGCAT := true
TARGET_USES_LOGD := true
